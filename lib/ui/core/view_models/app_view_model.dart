import 'dart:async';

import 'package:flutter/material.dart';
import '../../../data/repositories/group_repository.dart';
import '../../../data/repositories/guest_auth_repository.dart';
import '../../../data/services/local_prefs_service.dart';
import '../../../data/services/notification_service.dart';
import '../../../data/services/push_api_service.dart';
import '../../../domain/models/group_model.dart';
import '../../../domain/models/guest_user.dart';

class AppViewModel extends ChangeNotifier {
  AppViewModel({
    required LocalPrefsService prefsService,
    required GuestAuthRepository authRepository,
    required GroupRepository groupRepository,
    required NotificationService notificationService,
    required PushApiService pushApiService,
  })  : _prefs = prefsService,
        _authRepo = authRepository,
        _groupRepo = groupRepository,
        _notifications = notificationService,
        _pushApi = pushApiService {
    _themeMode = _prefs.getThemeMode();
    _locale = _prefs.getLocale();
    _isGridView = _prefs.getIsGridView();
    _activeGroupId = _prefs.getLastGroupId();
  }

  final LocalPrefsService _prefs;
  final GuestAuthRepository _authRepo;
  final GroupRepository _groupRepo;
  final NotificationService _notifications;
  final PushApiService _pushApi;

  bool _isBootstrapping = true;
  bool get isBootstrapping => _isBootstrapping;

  GuestUser? _guest;
  GuestUser? get guest => _guest;
  bool get hasProfile => _guest != null && _guest!.displayName.isNotEmpty;

  late ThemeMode _themeMode;
  ThemeMode get themeMode => _themeMode;

  late Locale _locale;
  Locale get locale => _locale;

  late bool _isGridView;
  bool get isGridView => _isGridView;

  String? _activeGroupId;
  String? get activeGroupId => _activeGroupId;

  List<GroupModel> _groups = const [];
  List<GroupModel> get groups => _groups;

  bool get notificationsAuthorized => _notifications.isAuthorized;

  String? _pendingDeepLinkCode;
  String? get pendingDeepLinkCode => _pendingDeepLinkCode;

  StreamSubscription<GuestUser?>? _guestSub;
  StreamSubscription<List<GroupModel>>? _groupsSub;

  Future<void> bootstrap() async {
    _isBootstrapping = true;
    notifyListeners();

    try {
      final existing = await _authRepo.fetchCurrentGuest();
      if (existing != null) {
        _guest = existing;
        _bindUserStreams(existing.uid);
        await _initNotifications(existing.uid);
      }
    } finally {
      _isBootstrapping = false;
      notifyListeners();
    }
  }

  void setPendingDeepLinkCode(String? code) {
    _pendingDeepLinkCode = code?.trim().toUpperCase();
    notifyListeners();
  }

  String? consumePendingDeepLinkCode() {
    final code = _pendingDeepLinkCode;
    _pendingDeepLinkCode = null;
    return code;
  }

  Future<void> saveGuestProfile({
    required String displayName,
    required int avatarColor,
  }) async {
    final user = await _authRepo.createOrUpdateGuest(
      displayName: displayName,
      avatarColor: avatarColor,
      locale: _locale.languageCode,
    );
    _guest = user;
    _bindUserStreams(user.uid);
    await _initNotifications(user.uid);
    notifyListeners();
  }

  Future<DeviceLinkCodeResult> createDeviceLinkCode() {
    return _pushApi.createDeviceLinkCode();
  }

  /// Links this device to an existing guest profile using a single-use 6-char
  /// sync code generated on the user's primary device.
  Future<bool> linkWithDeviceCode(String rawInput) async {
    final customToken = await _pushApi.redeemDeviceLinkCode(rawInput);
    if (customToken == null || customToken.isEmpty) return false;

    final linkedUser = await _authRepo.signInWithCustomToken(customToken);
    if (linkedUser == null) return false;

    _guest = linkedUser;
    _groups = const [];
    _bindUserStreams(linkedUser.uid);
    await _initNotifications(linkedUser.uid);
    if (_notifications.isAuthorized) {
      await _notifications.requestPermission(
        onToken: (token) => _authRepo.saveFcmToken(linkedUser.uid, token),
      );
    }
    notifyListeners();
    return true;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _prefs.setThemeMode(mode);
    notifyListeners();
  }

  Future<void> setLocale(Locale locale) async {
    _locale = locale;
    await _prefs.setLocale(locale);
    if (_guest != null) {
      await _authRepo.updateLocale(_guest!.uid, locale.languageCode);
    }
    notifyListeners();
  }

  Future<void> setGridView(bool value) async {
    _isGridView = value;
    await _prefs.setIsGridView(value);
    notifyListeners();
  }

  Future<void> setActiveGroupId(String? groupId) async {
    _activeGroupId = groupId;
    await _prefs.setLastGroupId(groupId);
    notifyListeners();
  }

  Future<bool> requestNotificationsPermission() async {
    final uid = _guest?.uid;
    if (uid == null) return false;
    final granted = await _notifications.requestPermission(
      onToken: (token) => _authRepo.saveFcmToken(uid, token),
    );
    notifyListeners();
    return granted;
  }

  Future<GroupModel> createGroup({
    required String name,
    String description = '',
  }) async {
    final user = _guest;
    if (user == null) {
      throw StateError('Guest profile is required before creating a group.');
    }
    final created = await _groupRepo.createGroup(
      creator: user,
      name: name,
      description: description,
    );
    await setActiveGroupId(created.id);
    return created;
  }

  Future<void> addPendingGroup(String groupId) async {
    final uid = _guest?.uid;
    if (uid == null) return;
    await _authRepo.addPendingGroup(uid, groupId);
  }

  Future<void> removePendingGroup(String groupId) async {
    final uid = _guest?.uid;
    if (uid == null) return;
    await _authRepo.removePendingGroup(uid, groupId);
  }

  void _bindUserStreams(String uid) {
    _guestSub?.cancel();
    _guestSub = _authRepo.streamGuest(uid).listen((updatedGuest) {
      if (updatedGuest != null) {
        _guest = updatedGuest;
        notifyListeners();
      }
    });

    _groupsSub?.cancel();
    _groupsSub = _groupRepo.streamUserGroups(uid).listen((userGroups) {
      final previousIds = _groups.map((g) => g.id).toSet();
      final nextIds = userGroups.map((g) => g.id).toSet();
      _groups = userGroups;

      // Sync offline-safe Android daily reminders for all active groups
      for (final g in userGroups) {
        _notifications.scheduleDailyGroupReminder(
          groupId: g.id,
          groupName: g.name,
          hour: g.notificationHour,
          minute: g.notificationMinute,
          localeCode: _locale.languageCode,
        );
      }
      for (final removedId in previousIds.difference(nextIds)) {
        _notifications.cancelGroupReminder(removedId);
      }

      // Auto-clean pendingGroupIds once approved into a group
      if (_guest != null) {
        final memberSet = userGroups.map((g) => g.id).toSet();
        for (final pendingId in _guest!.pendingGroupIds) {
          if (memberSet.contains(pendingId)) {
            _authRepo.removePendingGroup(uid, pendingId);
          }
        }
      }
      if (_activeGroupId != null &&
          !userGroups.any((g) => g.id == _activeGroupId)) {
        _activeGroupId = userGroups.isNotEmpty ? userGroups.first.id : null;
      }
      notifyListeners();
    });
  }

  Future<void> _initNotifications(String uid) async {
    await _notifications.initialize(
      onToken: (token) => _authRepo.saveFcmToken(uid, token),
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _guestSub?.cancel();
    _groupsSub?.cancel();
    super.dispose();
  }
}
