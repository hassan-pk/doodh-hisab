import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../core/values.dart';
import '../data/milk_repository.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/walkthrough_screen.dart';
import '../features/history/history_screen.dart';
import '../features/settlement/settlement_screen.dart';
import '../shared/components.dart';
import '../shared/dairy_navigation.dart';
import 'diary_controller.dart';
import 'theme.dart';

class DoodhHisabApp extends StatelessWidget {
  const DoodhHisabApp({super.key, this.repository});
  final MilkRepository? repository;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: Words.appName,
    debugShowCheckedModeBanner: false,
    supportedLocales: const [Locale('en'), Locale('ur')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: dairyTheme(),
    home: DiaryShell(repository: repository),
  );
}

class DiaryShell extends StatefulWidget {
  const DiaryShell({super.key, this.repository});
  final MilkRepository? repository;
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
    if (d != null &&
        !d.loading &&
        d.error != Words.loadError &&
        !d.walkthroughCompleted) {
      return WalkthroughScreen(busy: d.busy, onFinish: _finishWalkthrough);
    }
    return Scaffold(
      appBar: AppBar(
        toolbarHeight:
            66 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.6),
        title: const BilingualText(
          Words.appTitle,
          urduSize: 20,
          englishSize: 11,
          bold: true,
        ),
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: DairyColors.cream,
        actions: [
          IconButton(
            tooltip: Words.aboutTooltip,
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              showDragHandle: true,
              builder: (_) => const SafeArea(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.all(28),
                    child: FriendlyEmptyState(
                      title: Words.appTitle,
                      subtitle: Words.about,
                    ),
                  ),
                ),
              ),
            ),
            icon: const Icon(Icons.info_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: diary == null
            ? (failed
                  ? _error(initialize)
                  : const Center(child: CircularProgressIndicator()))
            : ListenableBuilder(
                listenable: diary!,
                builder: (context, _) {
                  final d = diary!;
                  if (d.loading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (d.error == Words.loadError) return _error(d.load);
                  return Stack(
                    children: [
                      AnimatedSwitcher(
                        duration: motionDuration(context, 240),
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, .025),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        layoutBuilder: (child, old) => Stack(
                          fit: StackFit.expand,
                          children: [
                            for (final widget in old)
                              IgnorePointer(child: widget),
                            ?child,
                          ],
                        ),
                        child: KeyedSubtree(
                          key: ValueKey(page.toString() + dateKey(today)),
                          child: switch (page) {
                            0 => HomeScreen(diary: d, today: today),
                            1 => HistoryScreen(diary: d, today: today),
                            _ => SettlementScreen(diary: d, today: today),
                          },
                        ),
                      ),
                      if (d.busy)
                        const Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: LinearProgressIndicator(),
                        ),
                    ],
                  );
                },
              ),
      ),
      bottomNavigationBar: DairyNavigation(
        selected: page,
        onChanged: (value) => setState(() => page = value),
      ),
    );
  }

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

  Widget _error(VoidCallback retry) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 48),
          const SizedBox(height: 16),
          const BilingualText(Words.loadError, centered: true),
          const SizedBox(height: 20),
          PrimaryActionButton(
            label: Words.retry,
            onPressed: retry,
            icon: Icons.refresh,
          ),
        ],
      ),
    ),
  );
}
