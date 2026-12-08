import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/repositories/group_repository.dart';
import 'data/repositories/guest_auth_repository.dart';
import 'data/services/app_update_service.dart';
import 'data/services/local_prefs_service.dart';
import 'data/services/notification_service.dart';
import 'data/services/push_api_service.dart';
import 'firebase_options.dart';
import 'l10n/generated/app_localizations.dart';
import 'ui/core/routing/app_router.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/core/view_models/app_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  final prefs = await SharedPreferences.getInstance();
  final prefsService = LocalPrefsService(prefs);
  final authRepo = GuestAuthRepository();
  final pushApiService = PushApiService();
  final groupRepo = GroupRepository(pushApiService: pushApiService);
  final notificationService = NotificationService();
  final appUpdateService = AppUpdateService();

  final appViewModel = AppViewModel(
    prefsService: prefsService,
    authRepository: authRepo,
    groupRepository: groupRepo,
    notificationService: notificationService,
    pushApiService: pushApiService,
  );
  await appViewModel.bootstrap();

  runApp(
    MultiProvider(
      providers: [
        Provider<GuestAuthRepository>.value(value: authRepo),
        Provider<GroupRepository>.value(value: groupRepo),
        Provider<NotificationService>.value(value: notificationService),
        Provider<AppUpdateService>.value(value: appUpdateService),
        ChangeNotifierProvider<AppViewModel>.value(value: appViewModel),
      ],
      child: ZapiraAttendanceApp(appViewModel: appViewModel),
    ),
  );
}

class ZapiraAttendanceApp extends StatefulWidget {
  const ZapiraAttendanceApp({super.key, required this.appViewModel});

  final AppViewModel appViewModel;

  @override
  State<ZapiraAttendanceApp> createState() => _ZapiraAttendanceAppState();
}

class _ZapiraAttendanceAppState extends State<ZapiraAttendanceApp> {
  late final GoRouter _router;
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<RemoteMessage>? _fgSub;

  @override
  void initState() {
    super.initState();
    _router = createAppRouter(widget.appViewModel);
    if (kIsWeb) {
      _fgSub = FirebaseMessaging.onMessage.listen((message) {
        final n = message.notification;
        if (n == null) return;
        final text = [
          if (n.title != null && n.title!.isNotEmpty) n.title!,
          if (n.body != null && n.body!.isNotEmpty) n.body!,
        ].join(' — ');
        if (text.isNotEmpty) {
          _messengerKey.currentState?.showSnackBar(
            SnackBar(content: Text(text), duration: const Duration(seconds: 5)),
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _fgSub?.cancel();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appVm = context.watch<AppViewModel>();

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      routerConfig: _router,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: appVm.themeMode,
      locale: appVm.locale,
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
