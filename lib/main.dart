import 'package:material_ui/material_ui.dart';

import 'data/repositories/piggy_bank_repository.dart';
import 'data/services/background_music_service.dart';
import 'ui/core/theme/pocket_pig_theme.dart';
import 'ui/features/piggy_bank/view_models/pocket_pig_view_model.dart';
import 'ui/features/piggy_bank/views/pocket_pig_screen.dart';

void main() {
  runApp(const PocketPigApp());
}

/// Root widget for the Pocket Pig interactive 3D piggy bank application.
class PocketPigApp extends StatefulWidget {
  const PocketPigApp({super.key, this.musicService});

  final BackgroundMusicService? musicService;

  @override
  State<PocketPigApp> createState() => _PocketPigAppState();
}

class _PocketPigAppState extends State<PocketPigApp>
    with WidgetsBindingObserver {
  late final PiggyBankRepository _repository;
  late final PocketPigViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _repository = PiggyBankRepository();
    _viewModel = PocketPigViewModel(
      repository: _repository,
      musicService: widget.musicService ?? AudioPlayersBackgroundMusicService(),
    )..startBackgroundMusic();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _viewModel.handleAppLifecycleState(state);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pocket Pig',
      debugShowCheckedModeBanner: false,
      theme: PocketPigTheme.light(),
      home: PocketPigScreen(viewModel: _viewModel),
    );
  }
}
