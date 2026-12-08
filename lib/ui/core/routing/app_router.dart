import 'package:go_router/go_router.dart';
import '../../features/group/views/group_workspace_screen.dart';
import '../../features/groups_hub/views/groups_hub_screen.dart';
import '../../features/groups_hub/views/join_group_screen.dart';
import '../../features/link_device/views/link_device_screen.dart';
import '../../features/onboarding/views/guest_onboarding_screen.dart';
import '../../features/settings/views/settings_screen.dart';
import '../view_models/app_view_model.dart';

GoRouter createAppRouter(AppViewModel appViewModel) {
  return GoRouter(
    initialLocation: '/groups',
    refreshListenable: appViewModel,
    redirect: (context, state) {
      if (appViewModel.isBootstrapping) return null;

      final loc = state.matchedLocation;
      final isJoinRoute = loc.startsWith('/join/');
      final isLinkRoute = loc == '/link' || loc.startsWith('/link/');
      final isWelcome = loc == '/welcome';

      if (!appViewModel.hasProfile) {
        if (isLinkRoute) return null;
        if (isJoinRoute) {
          final code = state.pathParameters['code'];
          if (code != null && code.isNotEmpty) {
            appViewModel.setPendingDeepLinkCode(code);
          }
        }
        return isWelcome ? null : '/welcome';
      }

      if (isWelcome) {
        final pendingCode = appViewModel.consumePendingDeepLinkCode();
        if (pendingCode != null && pendingCode.isNotEmpty) {
          return '/join/$pendingCode';
        }
        return '/groups';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const GuestOnboardingScreen(),
      ),
      GoRoute(
        path: '/groups',
        builder: (context, state) => const GroupsHubScreen(),
      ),
      GoRoute(
        path: '/join/:code',
        builder: (context, state) => JoinGroupScreen(
          initialCode: state.pathParameters['code'] ?? '',
        ),
      ),
      GoRoute(
        path: '/join',
        builder: (context, state) => const JoinGroupScreen(initialCode: ''),
      ),
      GoRoute(
        path: '/group/:groupId',
        builder: (context, state) => GroupWorkspaceScreen(
          groupId: state.pathParameters['groupId']!,
        ),
      ),
      GoRoute(
        path: '/link/:code',
        builder: (context, state) => LinkDeviceScreen(
          initialCode: state.pathParameters['code'] ?? '',
        ),
      ),
      GoRoute(
        path: '/link',
        builder: (context, state) => const LinkDeviceScreen(initialCode: ''),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
}
