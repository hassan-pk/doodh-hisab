import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../core/values.dart';
import '../data/milk_repository.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/walkthrough_screen.dart';
import '../features/backup/backup_sheet.dart';
import '../features/backup/diary_files.dart';
import '../features/history/history_screen.dart';
import '../features/settlement/settlement_screen.dart';
import '../shared/components.dart';
import '../shared/dairy_navigation.dart';
import '../shared/truck_art.dart';
import 'diary_controller.dart';
import 'theme.dart';

class DoodhHisabApp extends StatelessWidget {
  const DoodhHisabApp({
    super.key,
    this.repository,
    this.files = const DiaryFiles(),
  });
  final DiaryFiles files;
  final MilkRepository? repository;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: Words.appName,
    debugShowCheckedModeBanner: false,
    supportedLocales: const [Locale('en'), Locale('ur')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: truckTheme(),
    home: DiaryShell(repository: repository, files: files),
  );
}

class DiaryShell extends StatefulWidget {
  const DiaryShell({super.key, this.repository, required this.files});
  final MilkRepository? repository;
  final DiaryFiles files;
  @override
  State<DiaryShell> createState() => _DiaryShellState();
}

class _DiaryShellState extends State<DiaryShell> with WidgetsBindingObserver {
  DiaryController? diary;
  bool failed = false;
  int page = 0;
  DateTime today = calendarDate(DateTime.now());
  Timer? timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    initialize();
    timer = Timer.periodic(const Duration(seconds: 30), (_) => checkDate());
  }

  Future<void> initialize() async {
    setState(() => failed = false);
    try {
      final repository = widget.repository ?? await MilkRepository.open();
      if (!mounted) {
        if (widget.repository == null) await repository.db.close();
        return;
      }
      diary = DiaryController(repository);
      await diary!.load();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  void checkDate() {
    final now = calendarDate(DateTime.now());
    if (now != today && mounted) setState(() => today = now);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) checkDate();
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    final d = diary;
    d?.dispose();
    if (widget.repository == null) d?.repository.db.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = diary;
    if (d == null) {
      return failed ? _shell(_error(initialize)) : _starting;
    }
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) {
        if (d.loading) return _starting;
        if (d.error == Words.loadError) return _shell(_error(d.load));
        if (!d.walkthroughCompleted) {
          return WalkthroughScreen(busy: d.busy, onFinish: _finishWalkthrough);
        }
        return _shell(
          Stack(
            children: [
              // A new day starts every tab afresh.
              _TabHost(
                key: ValueKey(dateKey(today)),
                selected: page,
                builder: (index) => switch (index) {
                  0 => HomeScreen(
                    diary: d,
                    today: today,
                    onAbout: _about,
                    onRecord: () => _open(1),
                    onHisab: () => _open(2),
                    onBackup: () =>
                        showBackupSheet(context, diary: d, files: widget.files),
                  ),
                  1 => HistoryScreen(diary: d, today: today),
                  _ => SettlementScreen(
                    diary: d,
                    today: today,
                    files: widget.files,
                    onRecord: () => _open(1),
                  ),
                },
              ),
              if (d.busy)
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(),
                ),
            ],
          ),
        );
      },
    );
  }

  /// Plain background matching the native splash while the diary opens.
  static const _starting = Scaffold(backgroundColor: TruckColors.teal);

  void _open(int value) {
    // Hidden tabs stay alive, so the rate field must give up the keyboard.
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => page = value);
  }

  void _about() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => const SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(28, 8, 28, 28),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BilingualText(
                  Words.appTitle,
                  centered: true,
                  urduSize: 24,
                  englishSize: 16,
                  bold: true,
                ),
                SizedBox(height: 14),
                BilingualText(Words.about, centered: true, urduSize: 17),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _shell(Widget body) => Scaffold(
    body: body,
    bottomNavigationBar: DairyNavigation(selected: page, onChanged: _open),
  );

  Future<void> _finishWalkthrough() async {
    final result = diary!.completeWalkthrough();
    setState(() {});
    final saved = await result;
    if (!mounted) return;
    setState(() {});
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: BilingualText(
            Words.error,
            color: Colors.white,
            urduSize: 17,
          ),
        ),
      );
    }
  }

  Widget _error(VoidCallback retry) => SafeArea(
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 48,
              color: TruckColors.gold,
            ),
            const SizedBox(height: 16),
            const BilingualText(
              Words.loadError,
              centered: true,
              color: TruckColors.cream,
            ),
            const SizedBox(height: 20),
            PrimaryActionButton(
              label: Words.retry,
              onPressed: retry,
              icon: Icons.refresh,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Keeps every visited tab alive, so switching never rebuilds a screen from
/// scratch. Each tab keeps the same widget structure whether shown or hidden.
class _TabHost extends StatefulWidget {
  const _TabHost({super.key, required this.selected, required this.builder});
  final int selected;
  final Widget Function(int index) builder;
  @override
  State<_TabHost> createState() => _TabHostState();
}

class _TabHostState extends State<_TabHost> {
  late final first = widget.selected;
  late final visited = <int>{first};

  @override
  Widget build(BuildContext context) {
    visited.add(widget.selected);
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var index = 0; index < 3; index++)
          if (visited.contains(index))
            _TabPane(
              key: ValueKey(index),
              active: index == widget.selected,
              fadeIn: index != first,
              child: widget.builder(index),
            )
          else
            SizedBox.shrink(key: ValueKey(index)),
      ],
    );
  }
}

class _TabPane extends StatefulWidget {
  const _TabPane({
    super.key,
    required this.active,
    required this.fadeIn,
    required this.child,
  });
  final bool active, fadeIn;
  final Widget child;
  @override
  State<_TabPane> createState() => _TabPaneState();
}

class _TabPaneState extends State<_TabPane>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(vsync: this);
  late final slide = controller.drive(
    Tween(begin: const Offset(0, .025), end: Offset.zero),
  );
  bool started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    controller.duration = motionDuration(context, 240);
    if (started) return;
    started = true;
    // The first tab appears at once; a tab opened later fades in.
    widget.fadeIn ? controller.forward() : controller.value = 1;
  }

  @override
  void didUpdateWidget(_TabPane old) {
    super.didUpdateWidget(old);
    if (widget.active == old.active) return;
    widget.active ? controller.forward() : controller.reverse();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, child) => Offstage(
      offstage: !widget.active && controller.isDismissed,
      child: child,
    ),
    child: TickerMode(
      enabled: widget.active,
      child: IgnorePointer(
        ignoring: !widget.active,
        child: ExcludeFocus(
          excluding: !widget.active,
          child: ExcludeSemantics(
            excluding: !widget.active,
            child: FadeTransition(
              opacity: controller,
              child: SlideTransition(position: slide, child: widget.child),
            ),
          ),
        ),
      ),
    ),
  );
}
