import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'game/cleave_game.dart';
import 'game/levels/level_data.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CleaveApp());
}

class CleaveApp extends StatelessWidget {
  const CleaveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CLEAVE',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF3EDE2),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF18181B),
          secondary: Color(0xFFD95D39),
          surface: Color(0xFFFAF6EE),
        ),
      ),
      home: const GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final CleaveGame _game;
  CleaveGameState? _state;

  @override
  void initState() {
    super.initState();
    _game = CleaveGame(
      onStateChanged: (newState) {
        if (mounted) setState(() => _state = newState);
      },
    );
  }

  void _openStagesDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final st = _state;
        return AlertDialog(
          backgroundColor: const Color(0xFFFAF6EE),
          shape: const RoundedRectangleBorder(
            side: BorderSide(color: Color(0xFF18181B), width: 2.5),
          ),
          title: const Text(
            'CLEAVE STUDIO · STAGES',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: Color(0xFF18181B),
              fontSize: 17,
            ),
          ),
          content: SizedBox(
            width: 340,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (st != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Rank: ${st.rank.title} · ${st.rank.xp} XP · Best Blitz: ${_game.rankStore.endlessBest}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF52525B),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 1.9,
                    ),
                    itemCount: _game.campaignLevels.length,
                    itemBuilder: (_, idx) {
                      final lvl = _game.campaignLevels[idx];
                      final stars = _game.rankStore.starsByStage[lvl.key] ?? 0;
                      return OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xFFF3EDE2),
                          side: const BorderSide(
                            color: Color(0xFF18181B),
                            width: 1.5,
                          ),
                          shape: const RoundedRectangleBorder(),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _game.loadCampaignStage(idx);
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '0${lvl.id} · ${lvl.badge}',
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xFF52525B),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              lvl.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF18181B),
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              '${'★' * stars}${'☆' * (3 - stars)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFFD97706),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF18181B),
                            foregroundColor: const Color(0xFFFAF6EE),
                            shape: const RoundedRectangleBorder(),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _game.loadDaily();
                          },
                          child: const Text('Daily Cut'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: Color(0xFF18181B),
                              width: 1.5,
                            ),
                            shape: const RoundedRectangleBorder(),
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _game.loadEndless();
                          },
                          child: const Text('Endless Blitz'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = _state;
    final lvl = st?.level;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // ZONE 1: HEADER STRIP
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: const BoxDecoration(
                color: Color(0xFFFAF6EE),
                border: Border(
                  bottom: BorderSide(color: Color(0xFF18181B), width: 2),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    color: const Color(0xFF18181B),
                    alignment: Alignment.center,
                    child: const Text(
                      'CL',
                      style: TextStyle(
                        color: Color(0xFFFAF6EE),
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lvl == null
                              ? 'STAGE 01'
                              : (lvl.isDaily
                                  ? 'DAILY CHALLENGE'
                                  : (lvl.isEndless
                                      ? 'ENDLESS BLITZ'
                                      : 'STAGE 0${lvl.id} · ${lvl.badge}')),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: Color(0xFF52525B),
                          ),
                        ),
                        Text(
                          lvl?.name ?? 'FIRST BALANCE',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF18181B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _CutsTray(
                    maxCuts: lvl?.maxCuts ?? 1,
                    cutsRemaining: st?.cutsRemaining ?? 1,
                  ),
                  const SizedBox(width: 8),
                  _StudioButton(label: 'Stages', onTap: _openStagesDialog),
                  const SizedBox(width: 6),
                  _StudioButton(label: 'Reset', onTap: _game.restartLevel),
                ],
              ),
            ),

            // ZONE 2: PLAYABLE STAGE
            Expanded(
              child: Stack(
                children: [
                  GameWidget(game: _game),
                  if (lvl != null)
                    Positioned(
                      top: 10,
                      left: 16,
                      right: 16,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3EDE2),
                            border: Border.all(
                              color: const Color(0xFF18181B),
                              width: 1.5,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0xFF18181B),
                                offset: Offset(3, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                color: const Color(0xFF18181B),
                                child: Text(
                                  lvl.badge,
                                  style: const TextStyle(
                                    color: Color(0xFFFAF6EE),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  lvl.subtitle,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF18181B),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (st?.warningMessage != null)
                    Positioned(
                      top: 52,
                      left: 16,
                      right: 16,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626),
                            border: Border.all(
                              color: const Color(0xFF18181B),
                              width: 1.5,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0xFF18181B),
                                offset: Offset(3, 3),
                              ),
                            ],
                          ),
                          child: Text(
                            st!.warningMessage!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (st?.result != null)
                    _ResultOverlay(
                      result: st!.result!,
                      rankTitle: st.rank.title,
                      onRetry: _game.restartLevel,
                      onNext: _game.nextLevel,
                    ),
                ],
              ),
            ),

            // ZONE 3: TELEMETRY & RANK DOCK
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: const BoxDecoration(
                color: Color(0xFFF3EDE2),
                border: Border(
                  top: BorderSide(color: Color(0xFF18181B), width: 2),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (st != null && lvl != null)
                    _TelemetryBody(state: st, level: lvl),
                  const SizedBox(height: 8),
                  if (st != null)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'RANK: ${st.rank.title.toUpperCase()} · ${st.rank.xp} XP',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF52525B),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Container(
                              height: 6,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE6DECE),
                                border: Border.all(
                                  color: const Color(0xFF18181B),
                                ),
                              ),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: st.rank.progress,
                                child: Container(color: const Color(0xFF18181B)),
                              ),
                            ),
                          ),
                        ),
                        Text(
                          '★ ${st.totalStars} / ${_game.campaignLevels.length * 3}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF52525B),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CutsTray extends StatelessWidget {
  final int maxCuts;
  final int cutsRemaining;

  const _CutsTray({required this.maxCuts, required this.cutsRemaining});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF3EDE2),
        border: Border.all(color: const Color(0xFF18181B), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'CUTS',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: Color(0xFF18181B),
            ),
          ),
          for (int i = 0; i < maxCuts; i++) ...[
            const SizedBox(width: 5),
            Transform.rotate(
              angle: 0.785,
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i < cutsRemaining
                      ? const Color(0xFFD95D39)
                      : Colors.transparent,
                  border: Border.all(color: const Color(0xFF18181B)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StudioButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _StudioButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF3EDE2),
          border: Border.all(color: const Color(0xFF18181B), width: 1.5),
          boxShadow: const [
            BoxShadow(color: Color(0xFF18181B), offset: Offset(2, 2)),
          ],
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: Color(0xFF18181B),
          ),
        ),
      ),
    );
  }
}

class _TelemetryBody extends StatelessWidget {
  final CleaveGameState state;
  final LevelDefinition level;

  const _TelemetryBody({required this.state, required this.level});

  @override
  Widget build(BuildContext context) {
    if (level.goalType == StageGoalType.ratio) {
      final hasSplit = state.pieceRatios.length >= 2;
      final r1 = hasSplit ? state.pieceRatios[0] : 1.0;
      final r2 = hasSplit ? state.pieceRatios[1] : 0.0;
      final targetPct = (level.targetRatio * 100).round();

      return Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${(r1 * 100).toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFD95D39),
                ),
              ),
              Text(
                'TARGET $targetPct% / ${100 - targetPct}%',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF52525B),
                ),
              ),
              Text(
                '${(r2 * 100).toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF2563EB),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Container(
            height: 12,
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFF18181B), width: 1.5),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: (r1 * 1000).round().clamp(1, 999),
                  child: Container(color: const Color(0xFFD95D39)),
                ),
                if (hasSplit)
                  Expanded(
                    flex: (r2 * 1000).round().clamp(1, 999),
                    child: Container(color: const Color(0xFF2563EB)),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        for (final sw in state.switches)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: sw.pressed
                  ? const Color(0xFFDCFCE7)
                  : const Color(0xFFFAF6EE),
              border: Border.all(
                color: sw.pressed
                    ? const Color(0xFF15803D)
                    : const Color(0xFF18181B),
                width: 1.5,
              ),
            ),
            child: Text(
              '${sw.pressed ? '✓' : '○'} ${sw.spec.label}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: sw.pressed
                    ? const Color(0xFF15803D)
                    : const Color(0xFF18181B),
              ),
            ),
          ),
        if (level.coreSpawn != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: state.coreFailed
                  ? const Color(0xFFFEE2E2)
                  : const Color(0xFFFAF6EE),
              border: Border.all(
                color: state.coreFailed
                    ? const Color(0xFFDC2626)
                    : const Color(0xFF18181B),
                width: 1.5,
              ),
            ),
            child: Text(
              state.coreFailed ? '✕ Core Hit Hazard' : '◆ Keep Amber Core Safe',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: state.coreFailed
                    ? const Color(0xFFDC2626)
                    : const Color(0xFF18181B),
              ),
            ),
          ),
      ],
    );
  }
}

class _ResultOverlay extends StatelessWidget {
  final CleaveResult result;
  final String rankTitle;
  final VoidCallback onRetry;
  final VoidCallback onNext;

  const _ResultOverlay({
    required this.result,
    required this.rankTitle,
    required this.onRetry,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0x8818181B),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF6EE),
          border: Border.all(color: const Color(0xFF18181B), width: 2.5),
          boxShadow: const [
            BoxShadow(color: Color(0xFF18181B), offset: Offset(7, 7)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  result.headline,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF18181B),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3EDE2),
                    border: Border.all(color: const Color(0xFF18181B), width: 1.5),
                  ),
                  child: Text(
                    result.grade,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF18181B),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${'★' * result.stars}${'☆' * (3 - result.stars)}',
              style: const TextStyle(fontSize: 28, color: Color(0xFFD97706)),
            ),
            const SizedBox(height: 8),
            Text(
              result.detail,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF18181B),
              ),
            ),
            if (result.xpEarned > 0) ...[
              const SizedBox(height: 6),
              Text(
                '+${result.xpEarned} XP · Rank: $rankTitle',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF52525B),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _StudioButton(label: 'Retry', onTap: onRetry),
                if (result.passed) ...[
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: onNext,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: const BoxDecoration(
                        color: Color(0xFF18181B),
                        boxShadow: [
                          BoxShadow(
                            color: Color(0xFFD95D39),
                            offset: Offset(3, 3),
                          ),
                        ],
                      ),
                      child: const Text(
                        'Next Stage →',
                        style: TextStyle(
                          color: Color(0xFFFAF6EE),
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
