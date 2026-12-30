import 'dart:ui';
import 'package:flame/events.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/services.dart';
import '../core/geometry/polygon_slicer.dart';
import '../core/progression/rank_store.dart';
import 'levels/level_data.dart';
import 'physics/arena_walls.dart';
import 'physics/sliceable_body.dart';
import 'vfx/cut_flash.dart';

enum CutPreviewStatus { idle, valid, invalidInside, blockedSteel, miss }

class CutPreviewInfo {
  final CutPreviewStatus status;
  final String warning;
  final List<Vector2> edgePoints;

  const CutPreviewInfo({
    this.status = CutPreviewStatus.idle,
    this.warning = '',
    this.edgePoints = const [],
  });
}

class CleaveResult {
  final bool passed;
  final int stars;
  final String grade;
  final String headline;
  final String detail;
  final int xpEarned;

  const CleaveResult({
    required this.passed,
    required this.stars,
    required this.grade,
    required this.headline,
    required this.detail,
    required this.xpEarned,
  });
}

class CleaveGameState {
  final LevelDefinition level;
  final int cutsRemaining;
  final List<double> pieceRatios;
  final List<FloorSwitchState> switches;
  final bool coreFailed;
  final String? warningMessage;
  final CleaveResult? result;
  final RankSnapshot rank;
  final int totalStars;

  const CleaveGameState({
    required this.level,
    required this.cutsRemaining,
    required this.pieceRatios,
    required this.switches,
    required this.coreFailed,
    required this.warningMessage,
    required this.result,
    required this.rank,
    required this.totalStars,
  });
}

class CleaveGame extends Forge2DGame with DragCallbacks {
  final void Function(CleaveGameState state) onStateChanged;
  final RankStore rankStore = RankStore();
  final List<LevelDefinition> campaignLevels = Phase1Levels.all();

  late LevelDefinition currentLevel;
  bool isDailyMode = false;
  bool isEndlessMode = false;
  int currentStageIndex = 0;
  int endlessRound = 1;

  int cutsRemaining = 1;
  double totalInitialArea = 1.0;

  Vector2? _dragStartWorld;
  Vector2? _dragEndWorld;
  CutPreviewInfo _preview = const CutPreviewInfo();

  final List<SliceablePolygonBody> _sliceables = [];
  final List<SliceablePolygonBody> _steelObstacles = [];
  SliceablePolygonBody? _coreBody;
  late ArenaWalls _arena;

  bool _hasSlicedOnce = false;
  bool _evaluated = false;
  bool _coreFailed = false;
  double _settledTimer = 0.0;
  String? _transientWarning;

  CleaveGame({required this.onStateChanged})
      : super(gravity: Vector2(0, 22.0), zoom: 24.0) {
    currentLevel = campaignLevels.first;
  }

  @override
  Color backgroundColor() => const Color(0xFFFAF6EE);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    camera.viewfinder.position = Vector2.zero();
    await loadCampaignStage(0);
  }

  Future<void> loadCampaignStage(int index) async {
    isDailyMode = false;
    isEndlessMode = false;
    currentStageIndex = index % campaignLevels.length;
    await _loadLevel(campaignLevels[currentStageIndex]);
  }

  Future<void> loadDaily() async {
    isDailyMode = true;
    isEndlessMode = false;
    await _loadLevel(Phase1Levels.dailyStage(DateTime.now()));
  }

  Future<void> loadEndless({int round = 1}) async {
    isDailyMode = false;
    isEndlessMode = true;
    endlessRound = round;
    await _loadLevel(Phase1Levels.endlessStage(round));
  }

  Future<void> _loadLevel(LevelDefinition level) async {
    currentLevel = level;
    for (final child in world.children.toList()) {
      child.removeFromParent();
    }
    _sliceables.clear();
    _steelObstacles.clear();
    _coreBody = null;
    _dragStartWorld = null;
    _dragEndWorld = null;
    _preview = const CutPreviewInfo();
    _hasSlicedOnce = false;
    _evaluated = false;
    _coreFailed = false;
    _settledTimer = 0.0;
    _transientWarning = null;
    cutsRemaining = level.maxCuts;

    final switchStates = level.switches.map((s) => FloorSwitchState(s)).toList();
    _arena = ArenaWalls(
      switches: switchStates,
      hazardZone: level.hazardZone,
    );
    await world.add(_arena);

    for (final steel in level.steelObstacles) {
      final sb = SliceablePolygonBody(
        vertices: steel.vertices,
        initialPosition: steel.position,
        startsStatic: true,
        kind: BodyKind.steel,
        fillColor: const Color(0xFF52525B),
      );
      _steelObstacles.add(sb);
      await world.add(sb);
    }

    final mainBody = SliceablePolygonBody(
      vertices: level.shapeVertices,
      initialPosition: level.spawnPosition,
      startsStatic: true,
      kind: BodyKind.sliceable,
      fillColor: const Color(0xFFD95D39),
    );
    totalInitialArea = mainBody.polygonArea;
    _sliceables.add(mainBody);
    await world.add(mainBody);

    if (level.coreSpawn != null) {
      final r = level.coreRadius;
      final oct = [
        Vector2(r, 0),
        Vector2(r * 0.7, r * 0.7),
        Vector2(0, r),
        Vector2(-r * 0.7, r * 0.7),
        Vector2(-r, 0),
        Vector2(-r * 0.7, -r * 0.7),
        Vector2(0, -r),
        Vector2(r * 0.7, -r * 0.7),
      ];
      _coreBody = SliceablePolygonBody(
        vertices: oct,
        initialPosition: level.coreSpawn!,
        startsStatic: true,
        kind: BodyKind.core,
        fillColor: const Color(0xFFF59E0B),
      );
      await world.add(_coreBody!);
    }

    _emitState();
  }

  void restartLevel() => _loadLevel(currentLevel);

  void nextLevel() {
    if (isEndlessMode) {
      loadEndless(round: endlessRound + 1);
    } else if (isDailyMode) {
      loadCampaignStage(0);
    } else {
      loadCampaignStage(currentStageIndex + 1);
    }
  }

  CutPreviewInfo _analyzeCut(Vector2 worldA, Vector2 worldB) {
    if ((worldB - worldA).length < 0.5) {
      return const CutPreviewInfo(status: CutPreviewStatus.idle);
    }

    for (final sb in _steelObstacles) {
      if (!sb.isLoaded) continue;
      final la = sb.toLocal(worldA);
      final lb = sb.toLocal(worldB);
      if (PolygonSlicer.pointInPolygon(la, sb.localVertices) ||
          PolygonSlicer.pointInPolygon(lb, sb.localVertices) ||
          PolygonSlicer.findCrossings(sb.localVertices, la, lb).isNotEmpty) {
        return const CutPreviewInfo(
          status: CutPreviewStatus.blockedSteel,
          warning: 'Forged steel cannot be cut!',
        );
      }
    }

    bool insideTrap = false;
    bool cleanSlice = false;
    final edgePts = <Vector2>[];

    for (final b in _sliceables) {
      if (!b.isLoaded) continue;
      final la = b.toLocal(worldA);
      final lb = b.toLocal(worldB);
      if (PolygonSlicer.pointInPolygon(la, b.localVertices) ||
          PolygonSlicer.pointInPolygon(lb, b.localVertices)) {
        insideTrap = true;
        continue;
      }
      final hits = PolygonSlicer.findCrossings(b.localVertices, la, lb);
      if (hits.length >= 2) {
        final pieces = PolygonSlicer.slicePolygon(b.localVertices, la, lb);
        if (pieces.length >= 2) {
          cleanSlice = true;
          for (final h in hits) {
            edgePts.add(b.toWorld(h.point));
          }
        }
      }
    }

    if (cleanSlice) {
      return CutPreviewInfo(
        status: CutPreviewStatus.valid,
        edgePoints: edgePts,
      );
    }
    if (insideTrap) {
      return const CutPreviewInfo(
        status: CutPreviewStatus.invalidInside,
        warning: 'Start & end your cut OUTSIDE the shape',
      );
    }
    return const CutPreviewInfo(status: CutPreviewStatus.miss);
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (cutsRemaining <= 0 || _evaluated) return;
    _dragStartWorld = screenToWorld(event.canvasPosition);
    _dragEndWorld = _dragStartWorld?.clone();
    _preview = const CutPreviewInfo();
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (_dragStartWorld == null) return;
    _dragEndWorld = screenToWorld(event.canvasEndPosition);
    _preview = _analyzeCut(_dragStartWorld!, _dragEndWorld!);
    final nextWarn =
        (_preview.status == CutPreviewStatus.invalidInside ||
                _preview.status == CutPreviewStatus.blockedSteel)
            ? _preview.warning
            : null;
    if (nextWarn != _transientWarning) {
      _transientWarning = nextWarn;
      _emitState();
    }
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (_dragStartWorld != null && _dragEndWorld != null) {
      _executeCut(_dragStartWorld!, _dragEndWorld!);
    }
    _dragStartWorld = null;
    _dragEndWorld = null;
    _preview = const CutPreviewInfo();
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    _dragStartWorld = null;
    _dragEndWorld = null;
    _preview = const CutPreviewInfo();
    _transientWarning = null;
    _emitState();
  }

  void _executeCut(Vector2 worldA, Vector2 worldB) {
    if (cutsRemaining <= 0 || _evaluated) return;
    final check = _analyzeCut(worldA, worldB);

    if (check.status == CutPreviewStatus.invalidInside ||
        check.status == CutPreviewStatus.blockedSteel) {
      HapticFeedback.vibrate();
      _transientWarning = check.warning;
      _emitState();
      return;
    }
    if (check.status != CutPreviewStatus.valid) {
      _transientWarning = null;
      _emitState();
      return;
    }

    const palette = [
      Color(0xFFD95D39),
      Color(0xFF2563EB),
      Color(0xFF15803D),
      Color(0xFFB45309),
    ];

    final spawned = <SliceablePolygonBody>[];
    final toRemove = <SliceablePolygonBody>[];

    for (final bodyComp in _sliceables) {
      final result = bodyComp.trySlice(
        worldA,
        worldB,
        palette: palette,
        colorOffset: spawned.length,
      );
      if (result.isNotEmpty) {
        toRemove.add(bodyComp);
        spawned.addAll(result);
      }
    }

    if (spawned.isEmpty) return;

    for (final oldBody in toRemove) {
      _sliceables.remove(oldBody);
      oldBody.removeFromParent();
    }
    for (final newBody in spawned) {
      _sliceables.add(newBody);
      world.add(newBody);
    }

    for (final b in _sliceables) {
      if (b.isLoaded && b.body.bodyType == BodyType.static) {
        b.body.setType(BodyType.dynamic);
      }
    }
    if (_coreBody != null &&
        _coreBody!.isLoaded &&
        _coreBody!.body.bodyType == BodyType.static) {
      _coreBody!.body.setType(BodyType.dynamic);
    }

    world.add(CutFlashEffect(start: worldA, end: worldB));
    HapticFeedback.mediumImpact();

    _transientWarning = null;
    cutsRemaining--;
    _hasSlicedOnce = true;
    _settledTimer = 0.0;
    _emitState();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!_hasSlicedOnce || _evaluated) return;

    // Update Floor Switches
    bool switchChanged = false;
    for (final sw in _arena.switches) {
      bool touching = false;
      for (final b in _sliceables) {
        if (!b.isLoaded || b.body.bodyType == BodyType.static) continue;
        for (final lv in b.localVertices) {
          final wv = b.toWorld(lv);
          if (wv.y >= _arena.floorY - 0.5 &&
              wv.x >= sw.spec.centerX - sw.spec.width * 0.5 &&
              wv.x <= sw.spec.centerX + sw.spec.width * 0.5) {
            touching = true;
            break;
          }
        }
        if (touching) break;
      }
      sw.holdTime = touching
          ? (sw.holdTime + dt).clamp(0.0, 0.4)
          : (sw.holdTime - dt * 2).clamp(0.0, 0.4);
      final nowPressed = sw.holdTime >= 0.2;
      if (nowPressed != sw.pressed) {
        sw.pressed = nowPressed;
        switchChanged = true;
      }
    }
    if (switchChanged) _emitState();

    // Update Core Hazard check
    final hz = currentLevel.hazardZone;
    if (hz != null && _coreBody != null && _coreBody!.isLoaded && !_coreFailed) {
      for (final lv in _coreBody!.localVertices) {
        final wv = _coreBody!.toWorld(lv);
        if (wv.y >= _arena.floorY - 0.45 &&
            wv.x >= hz.leftX &&
            wv.x <= hz.rightX) {
          _coreFailed = true;
          _evaluateLevel(forcedFail: true);
          return;
        }
      }
    }

    final allSlow = _sliceables.every((b) {
      if (!b.isLoaded) return false;
      return b.body.linearVelocity.length2 < 0.08 &&
          b.body.angularVelocity.abs() < 0.08;
    });

    final allSwitchesDone =
        _arena.switches.isNotEmpty && _arena.switches.every((s) => s.pressed);

    if ((cutsRemaining == 0 && allSlow) || (allSwitchesDone && allSlow)) {
      _settledTimer += dt;
      if (_settledTimer >= 0.6) {
        _evaluateLevel();
      }
    } else {
      _settledTimer = 0.0;
    }
  }

  void _evaluateLevel({bool forcedFail = false}) {
    if (_evaluated) return;
    _evaluated = true;

    bool passed = false;
    int stars = 0;
    String grade = 'MISS';
    String headline = 'TRY AGAIN';
    String detail = '';

    if (currentLevel.goalType == StageGoalType.ratio) {
      final ratios = _computeRatios();
      double bestErr = 1.0;
      double bestMatch = ratios.first;
      for (final r in ratios) {
        final err = (r - currentLevel.targetRatio).abs();
        if (err < bestErr) {
          bestErr = err;
          bestMatch = r;
        }
      }
      passed = ratios.length >= 2 && bestErr <= currentLevel.tolerance;
      if (passed) {
        stars = bestErr <= 0.01 ? 3 : (bestErr <= 0.025 ? 2 : 1);
        grade = stars == 3 ? 'GRADE S' : (stars == 2 ? 'GRADE A' : 'GRADE B');
        headline = 'STAGE CLEARED';
      }
      final p1 = (bestMatch * 100).toStringAsFixed(1);
      final p2 = ((1 - bestMatch) * 100).toStringAsFixed(1);
      detail = '$p1% / $p2% · Error ±${(bestErr * 100).toStringAsFixed(1)}%';
    } else if (currentLevel.goalType == StageGoalType.floorSwitch) {
      final pressedCount = _arena.switches.where((s) => s.pressed).length;
      passed = pressedCount == _arena.switches.length;
      stars = passed ? 3 : 0;
      grade = passed ? 'GRADE S' : 'INCOMPLETE';
      headline = passed ? 'STAGE CLEARED' : 'TRY AGAIN';
      detail = '$pressedCount / ${_arena.switches.length} switches pressed';
    } else {
      passed = !forcedFail && !_coreFailed;
      stars = passed ? 3 : 0;
      grade = passed ? 'GRADE S' : 'SHATTERED';
      headline = passed ? 'STAGE CLEARED' : 'CORE SHATTERED';
      detail = passed
          ? 'Surgical weight removal succeeded'
          : 'Amber Core hit the red hazard zone';
    }

    int xpEarned = 0;
    if (passed) {
      HapticFeedback.heavyImpact();
      xpEarned = stars * 50 + (isDailyMode ? 100 : 0);
      rankStore.recordWin(
        stageKey: currentLevel.key,
        stars: stars,
        xpGain: xpEarned,
        endlessRound: isEndlessMode ? endlessRound : null,
      );
    }

    _emitState(
      result: CleaveResult(
        passed: passed,
        stars: stars,
        grade: grade,
        headline: headline,
        detail: detail,
        xpEarned: xpEarned,
      ),
    );
  }

  List<double> _computeRatios() {
    if (totalInitialArea <= 0) return [1.0];
    return _sliceables
        .map((b) => (b.polygonArea / totalInitialArea).clamp(0.0, 1.0))
        .toList()
      ..sort((a, b) => b.compareTo(a));
  }

  void _emitState({CleaveResult? result}) {
    onStateChanged(
      CleaveGameState(
        level: currentLevel,
        cutsRemaining: cutsRemaining,
        pieceRatios: _computeRatios(),
        switches: _arena.switches,
        coreFailed: _coreFailed,
        warningMessage: _transientWarning,
        result: result,
        rank: rankStore.snapshot,
        totalStars: rankStore.totalStars,
      ),
    );
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    if (_dragStartWorld != null && _dragEndWorld != null) {
      final a = worldToScreen(_dragStartWorld!).toOffset();
      final b = worldToScreen(_dragEndWorld!).toOffset();

      final isErr = _preview.status == CutPreviewStatus.invalidInside ||
          _preview.status == CutPreviewStatus.blockedSteel;
      final isValid = _preview.status == CutPreviewStatus.valid;
      final color = isErr
          ? const Color(0xFFDC2626)
          : (isValid ? const Color(0xFF18181B) : const Color(0xFF71717A));

      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = color
          ..strokeWidth = isValid ? 2.6 : 2.0
          ..strokeCap = StrokeCap.round,
      );

      for (final pt in [a, b]) {
        canvas.drawCircle(
          pt,
          5.0,
          Paint()..color = isErr ? const Color(0xFFDC2626) : const Color(0xFFFAF6EE),
        );
        canvas.drawCircle(
          pt,
          5.0,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      }

      for (final epWorld in _preview.edgePoints) {
        final ep = worldToScreen(epWorld).toOffset();
        canvas.drawCircle(ep, 4.5, Paint()..color = const Color(0xFFD95D39));
        canvas.drawCircle(
          ep,
          4.5,
          Paint()
            ..color = const Color(0xFF18181B)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8,
        );
      }
    }
  }
}
