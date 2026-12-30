import 'dart:math' as math;
import 'package:flame/extensions.dart';
import '../../core/geometry/polygon_slicer.dart';

enum StageGoalType { ratio, floorSwitch, surgical }

class SteelObstacleSpec {
  final Vector2 position;
  final List<Vector2> vertices;

  const SteelObstacleSpec({
    required this.position,
    required this.vertices,
  });
}

class FloorSwitchSpec {
  final double centerX;
  final double width;
  final String label;

  const FloorSwitchSpec({
    required this.centerX,
    required this.width,
    required this.label,
  });
}

class HazardZoneSpec {
  final double leftX;
  final double rightX;

  const HazardZoneSpec({required this.leftX, required this.rightX});
}

class LevelDefinition {
  final int id;
  final String key;
  final String badge;
  final String name;
  final String subtitle;
  final StageGoalType goalType;
  final List<Vector2> shapeVertices;
  final Vector2 spawnPosition;
  final double targetRatio;
  final double tolerance;
  final int maxCuts;
  final List<SteelObstacleSpec> steelObstacles;
  final List<FloorSwitchSpec> switches;
  final HazardZoneSpec? hazardZone;
  final Vector2? coreSpawn;
  final double coreRadius;
  final bool isDaily;
  final bool isEndless;

  const LevelDefinition({
    required this.id,
    required this.key,
    required this.badge,
    required this.name,
    required this.subtitle,
    required this.goalType,
    required this.shapeVertices,
    required this.spawnPosition,
    this.targetRatio = 0.5,
    this.tolerance = 0.05,
    this.maxCuts = 1,
    this.steelObstacles = const [],
    this.switches = const [],
    this.hazardZone,
    this.coreSpawn,
    this.coreRadius = 0.75,
    this.isDaily = false,
    this.isEndless = false,
  });
}

class Phase1Levels {
  static List<LevelDefinition> all() => [
        LevelDefinition(
          id: 1,
          key: 's1',
          badge: 'SPLIT',
          name: 'FIRST BALANCE',
          subtitle: 'Cut into an exact 50% / 50% balance',
          goalType: StageGoalType.ratio,
          spawnPosition: Vector2(0, -2.0),
          targetRatio: 0.50,
          tolerance: 0.055,
          maxCuts: 1,
          shapeVertices: [
            Vector2(-4.2, -1.8),
            Vector2(4.2, -1.8),
            Vector2(4.2, 1.8),
            Vector2(-4.2, 1.8),
          ],
        ),
        LevelDefinition(
          id: 2,
          key: 's2',
          badge: 'SWITCH',
          name: 'OVERHANG DROP',
          subtitle: 'Slice a piece to land on the green switch',
          goalType: StageGoalType.floorSwitch,
          spawnPosition: Vector2(0, -2.4),
          maxCuts: 1,
          shapeVertices: [
            Vector2(-3.8, -3.0),
            Vector2(-0.7, -3.0),
            Vector2(-0.7, 0.5),
            Vector2(4.4, 0.5),
            Vector2(4.4, 2.7),
            Vector2(-3.8, 2.7),
          ],
          switches: const [
            FloorSwitchSpec(centerX: 2.9, width: 3.2, label: 'Switch A'),
          ],
        ),
        LevelDefinition(
          id: 3,
          key: 's3',
          badge: 'STEEL',
          name: 'FORGED GUARD',
          subtitle: 'Steel blocks the center — slice a 33% / 67% split',
          goalType: StageGoalType.ratio,
          spawnPosition: Vector2(0, -2.2),
          targetRatio: 0.333,
          tolerance: 0.045,
          maxCuts: 1,
          shapeVertices: [
            Vector2(-4.4, -2.2),
            Vector2(4.4, -2.2),
            Vector2(3.7, 2.2),
            Vector2(-3.7, 2.2),
          ],
          steelObstacles: [
            SteelObstacleSpec(
              position: Vector2(0, -2.2),
              vertices: [
                Vector2(-1.2, -3.2),
                Vector2(1.2, -3.2),
                Vector2(1.2, 3.2),
                Vector2(-1.2, 3.2),
              ],
            ),
          ],
        ),
        LevelDefinition(
          id: 4,
          key: 's4',
          badge: 'PROTECT',
          name: 'FRAGILE CORE',
          subtitle: 'Cut away right weight so Amber Core avoids red hazard',
          goalType: StageGoalType.surgical,
          spawnPosition: Vector2(-0.5, -2.8),
          maxCuts: 1,
          shapeVertices: [
            Vector2(-4.4, -1.1),
            Vector2(4.4, -1.1),
            Vector2(4.4, 1.2),
            Vector2(-4.4, 1.2),
          ],
          steelObstacles: [
            SteelObstacleSpec(
              position: Vector2(1.4, 8.2),
              vertices: [
                Vector2(-2.3, -1.1),
                Vector2(2.3, 0.55),
                Vector2(2.3, 1.1),
                Vector2(-2.3, 1.1),
              ],
            ),
          ],
          hazardZone: const HazardZoneSpec(leftX: 1.6, rightX: 8.5),
          coreSpawn: Vector2(-3.0, -4.7),
          coreRadius: 0.75,
        ),
        LevelDefinition(
          id: 5,
          key: 's5',
          badge: '2-CUT',
          name: 'TWIN MONOLITH',
          subtitle: 'Use 2 cuts to press BOTH floor switches',
          goalType: StageGoalType.floorSwitch,
          spawnPosition: Vector2(0, -2.8),
          maxCuts: 2,
          shapeVertices: [
            Vector2(-4.6, -2.4),
            Vector2(4.6, -2.4),
            Vector2(4.6, -0.4),
            Vector2(1.2, -0.4),
            Vector2(1.2, 2.8),
            Vector2(-1.2, 2.8),
            Vector2(-1.2, -0.4),
            Vector2(-4.6, -0.4),
          ],
          switches: const [
            FloorSwitchSpec(centerX: -4.1, width: 2.8, label: 'Left Pad'),
            FloorSwitchSpec(centerX: 4.1, width: 2.8, label: 'Right Pad'),
          ],
        ),
        LevelDefinition(
          id: 6,
          key: 's6',
          badge: 'RAMP',
          name: 'RICOCHET BANK',
          subtitle: 'Slice a wedge down the ramp onto the switch',
          goalType: StageGoalType.floorSwitch,
          spawnPosition: Vector2(-2.6, -3.8),
          maxCuts: 1,
          shapeVertices: [
            Vector2(-2.6, -2.1),
            Vector2(2.6, -2.1),
            Vector2(2.6, 1.7),
            Vector2(-2.6, 1.7),
          ],
          steelObstacles: [
            SteelObstacleSpec(
              position: Vector2(-2.5, 7.3),
              vertices: [
                Vector2(-4.4, -1.6),
                Vector2(3.7, 1.5),
                Vector2(3.7, 2.2),
                Vector2(-4.4, 2.2),
              ],
            ),
          ],
          switches: const [
            FloorSwitchSpec(centerX: 4.4, width: 3.1, label: 'Target Pad'),
          ],
        ),
      ];

  static LevelDefinition dailyStage(DateTime date) {
    final dateKey =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final seed = dateKey.codeUnits.fold<int>(0, (h, c) => (h * 31 + c) & 0x7fffffff);
    final rng = math.Random(seed);
    final sides = 6 + rng.nextInt(3);
    final poly = PolygonSlicer.regularOrIrregularPolygon(
      sides: sides,
      radius: 3.6,
      rng: rng,
    );
    const ratioOptions = [0.5, 0.5, 0.333, 0.25];
    final target = ratioOptions[rng.nextInt(ratioOptions.length)];
    final pct = (target * 100).round();

    return LevelDefinition(
      id: 0,
      key: 'daily_$dateKey',
      badge: 'DAILY',
      name: 'DAILY CUT · $dateKey',
      subtitle: 'Global daily challenge — slice $pct% / ${100 - pct}%',
      goalType: StageGoalType.ratio,
      spawnPosition: Vector2(0, -2.2),
      targetRatio: target,
      tolerance: 0.04,
      maxCuts: 1,
      shapeVertices: poly,
      isDaily: true,
    );
  }

  static LevelDefinition endlessStage(int round) {
    final rng = math.Random();
    final poly = PolygonSlicer.regularOrIrregularPolygon(
      sides: 5 + (round % 4),
      radius: 3.5,
      rng: rng,
    );
    const ratioOptions = [0.5, 0.5, 0.333, 0.25];
    final target = ratioOptions[round % ratioOptions.length];
    final pct = (target * 100).round();

    return LevelDefinition(
      id: round,
      key: 'endless_$round',
      badge: 'BLITZ',
      name: 'ENDLESS ROUND $round',
      subtitle: 'Keep the streak alive — $pct% / ${100 - pct}%',
      goalType: StageGoalType.ratio,
      spawnPosition: Vector2(0, -2.2),
      targetRatio: target,
      tolerance: math.max(0.025, 0.055 - round * 0.002),
      maxCuts: 1,
      shapeVertices: poly,
      isEndless: true,
    );
  }
}
