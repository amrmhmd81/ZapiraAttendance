import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../domain/models/guest_user.dart';

class GuestAuthRepository {
  GuestAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _db.collection('users');

  String? get currentUid => _auth.currentUser?.uid;

  Future<User> ensureAnonymousUser() async {
    final existing = _auth.currentUser;
    if (existing != null) return existing;
    final credential = await _auth.signInAnonymously();
    return credential.user!;
  }

  Future<GuestUser?> fetchCurrentGuest() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    final doc = await _usersRef.doc(user.uid).get();
    if (!doc.exists) return null;
    final guest = GuestUser.fromFirestore(doc);
    if (guest.displayName.isEmpty) return null;
    return guest;
  }

  Future<GuestUser?> signInWithCustomToken(String customToken) async {
    await _auth.signInWithCustomToken(customToken);
    return fetchCurrentGuest();
  }

  Stream<GuestUser?> streamGuest(String uid) {
    return _usersRef.doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return GuestUser.fromFirestore(doc);
    });
  }

  Future<GuestUser> createOrUpdateGuest({
    required String displayName,
    required int avatarColor,
    required String locale,
  }) async {
    final user = await ensureAnonymousUser();
    final ref = _usersRef.doc(user.uid);
    final existingDoc = await ref.get();
    final now = DateTime.now();

    if (existingDoc.exists) {
      final existing = GuestUser.fromFirestore(existingDoc);
      final updated = existing.copyWith(
        displayName: displayName.trim(),
        avatarColor: avatarColor.clamp(0, 7),
        locale: locale,
        updatedAt: now,
      );
      await ref.update({
        'displayName': updated.displayName,
        'avatarColor': updated.avatarColor,
        'locale': updated.locale,
        'updatedAt': Timestamp.fromDate(now),
      });

      // Propagate displayName / avatarColor to the user's group memberships
      final groupsSnap = await _db
          .collection('groups')
          .where('memberIds', arrayContains: user.uid)
          .get();
      if (groupsSnap.docs.isNotEmpty) {
        final batch = _db.batch();
        for (final groupDoc in groupsSnap.docs) {
          batch.update(
            groupDoc.reference.collection('members').doc(user.uid),
            {
              'displayName': updated.displayName,
              'avatarColor': updated.avatarColor,
            },
          );
        }
        await batch.commit();
      }
      return updated;
    }

    final guest = GuestUser(
      uid: user.uid,
      displayName: displayName.trim(),
      avatarColor: avatarColor.clamp(0, 7),
      locale: locale,
      createdAt: now,
      updatedAt: now,
    );
    await ref.set(guest.toFirestore());
    return guest;
  }

  Future<void> saveFcmToken(String uid, String token) async {
    final doc = await _usersRef.doc(uid).get();
    if (!doc.exists) return;
    final current = GuestUser.fromFirestore(doc);
    final tokens = {...current.fcmTokens, token}.toList();
    final trimmed = tokens.length > 10
        ? tokens.sublist(tokens.length - 10)
        : tokens;
    await _usersRef.doc(uid).update({
      'fcmTokens': trimmed,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> updateLocale(String uid, String locale) async {
    final doc = await _usersRef.doc(uid).get();
    if (!doc.exists) return;
    await _usersRef.doc(uid).update({
      'locale': locale == 'en' ? 'en' : 'ar',
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> addPendingGroup(String uid, String groupId) async {
    final doc = await _usersRef.doc(uid).get();
    if (!doc.exists) return;
    final current = GuestUser.fromFirestore(doc);
    if (current.pendingGroupIds.contains(groupId)) return;
    final updated = [...current.pendingGroupIds, groupId].take(20).toList();
    await _usersRef.doc(uid).update({
      'pendingGroupIds': updated,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> removePendingGroup(String uid, String groupId) async {
    final doc = await _usersRef.doc(uid).get();
    if (!doc.exists) return;
    final current = GuestUser.fromFirestore(doc);
    if (!current.pendingGroupIds.contains(groupId)) return;
    final updated =
        current.pendingGroupIds.where((id) => id != groupId).toList();
    await _usersRef.doc(uid).update({
      'pendingGroupIds': updated,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }
}
