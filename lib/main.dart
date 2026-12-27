import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'data/local/pocket_pig_database.dart';
import 'data/repositories/piggy_bank_repository.dart';
import 'data/services/auth_service.dart';
import 'data/services/background_music_service.dart';
import 'data/services/notification_service.dart';
import 'data/services/remote_piggy_api_service.dart';
import 'ui/core/theme/pocket_pig_theme.dart';
import 'ui/features/auth/views/auth_screen.dart';
import 'ui/features/piggy_bank/view_models/pocket_pig_view_model.dart';
import 'ui/features/piggy_bank/views/pocket_pig_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PocketPigApp(requireAuth: true));
}

/// Root widget for the Pocket Pig interactive 3D piggy bank application.
class PocketPigApp extends StatefulWidget {
  const PocketPigApp({
    super.key,
    this.musicService,
    this.authService,
    this.localStore,
    this.remoteApi,
    this.notificationService,
    this.requireAuth = false,
  });

  final BackgroundMusicService? musicService;
  final AuthService? authService;
  final LocalPiggyStore? localStore;
  final RemotePiggyApiService? remoteApi;
  final NotificationService? notificationService;

  /// When `true` (default in production `main()`), displays [AuthScreen]
  /// (Register / Login / Guest) before entering the main piggy bank stage.
  final bool requireAuth;

  @override
  State<PocketPigApp> createState() => _PocketPigAppState();
}

class _PocketPigAppState extends State<PocketPigApp>
    with WidgetsBindingObserver {
  late final LocalPiggyStore _localStore;
  late final RemotePiggyApiService _remoteApi;
  late final AuthService _authService;
  late final NotificationService _notificationService;
  late final PiggyBankRepository _repository;
  late final PocketPigViewModel _viewModel;
  late final bool _ownsAuthService;
  late final bool _ownsNotificationService;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final isProduction = widget.requireAuth;
    _localStore =
        widget.localStore ??
        (isProduction ? createDefaultLocalPiggyStore() : InMemoryPiggyStore());
    _remoteApi = widget.remoteApi ?? RemotePiggyApiService();
    _ownsAuthService = widget.authService == null;
    _authService = widget.authService ?? AuthService();
    _ownsNotificationService = widget.notificationService == null;
    _notificationService =
        widget.notificationService ??
        NotificationService(
          localStore: _localStore,
          remoteApi: _remoteApi,
          enablePlatformPlugins: isProduction,
        );

    _repository = PiggyBankRepository(
      localStore: _localStore,
      remoteApi: _remoteApi,
    );
    _viewModel = PocketPigViewModel(
      repository: _repository,
      musicService: widget.musicService ?? AudioPlayersBackgroundMusicService(),
      authService: _authService,
      notificationService: _notificationService,
    )..startBackgroundMusic();

    if (!widget.requireAuth && !_authService.hasEnteredApp) {
      _authService.enterGuestMode();
    }

    unawaited(_bootstrapAsync());
  }

  Future<void> _bootstrapAsync() async {
    await _notificationService.initialize();
    await _viewModel.hydrateLocalData();
    if (widget.requireAuth) {
      await _authService.initialize();
      if (_authService.isAuthenticated) {
        await _viewModel.syncWithServer();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _viewModel.handleAppLifecycleState(state);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _viewModel.dispose();
    if (_ownsNotificationService) {
      _notificationService.dispose();
    }
    if (_ownsAuthService) {
      _authService.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pocket Pig',
      debugShowCheckedModeBanner: false,
      theme: PocketPigTheme.light(),
      home: ListenableBuilder(
        listenable: _authService,
        builder: (BuildContext context, Widget? child) {
          if (widget.requireAuth && !_authService.hasEnteredApp) {
            return AuthScreen(
              authService: _authService,
              onAuthenticated: () => unawaited(_viewModel.syncWithServer()),
              onContinueAsGuest: () => _viewModel.disconnectRemoteSession(),
            );
          }
          return PocketPigScreen(viewModel: _viewModel);
        },
      ),
    );
  }
}
