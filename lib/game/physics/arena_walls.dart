import 'dart:ui';
import 'package:flame_forge2d/flame_forge2d.dart';
import '../levels/level_data.dart';

class FloorSwitchState {
  final FloorSwitchSpec spec;
  double holdTime = 0.0;
  bool pressed = false;

  FloorSwitchState(this.spec);
}

class ArenaWalls extends BodyComponent {
  final double halfWidth;
  final double floorY;
  final double ceilingY;
  final List<FloorSwitchState> switches;
  final HazardZoneSpec? hazardZone;

  ArenaWalls({
    this.halfWidth = 8.5,
    this.floorY = 9.2,
    this.ceilingY = -12.0,
    this.switches = const [],
    this.hazardZone,
  });

  @override
  Body createBody() {
    final bodyDef = BodyDef(type: BodyType.static);
    final wallBody = world.createBody(bodyDef);

    final edges = [
      (Vector2(-halfWidth, floorY), Vector2(halfWidth, floorY)),
      (Vector2(-halfWidth, ceilingY), Vector2(-halfWidth, floorY)),
      (Vector2(halfWidth, ceilingY), Vector2(halfWidth, floorY)),
    ];

    for (final (a, b) in edges) {
      final edge = EdgeShape()..set(a, b);
      wallBody.createFixture(
        FixtureDef(edge, friction: 0.65, restitution: 0.15),
      );
    }
    return wallBody;
  }

  @override
  void render(Canvas canvas) {
    // Subtle pit walls
    final wallPaint = Paint()
      ..color = const Color(0xFFD6CFC0)
      ..strokeWidth = 0.09
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(-halfWidth, ceilingY),
      Offset(-halfWidth, floorY),
      wallPaint,
    );
    canvas.drawLine(
      Offset(halfWidth, ceilingY),
      Offset(halfWidth, floorY),
      wallPaint,
    );

    // Hazard strip on floor
    if (hazardZone != null) {
      final hz = hazardZone!;
      final rect = Rect.fromLTRB(hz.leftX, floorY - 0.42, hz.rightX, floorY);
      canvas.drawRect(rect, Paint()..color = const Color(0xFFFECACA));
      canvas.drawRect(
        rect,
        Paint()
          ..color = const Color(0xFFDC2626)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.08,
      );
    }

    // Floor switches
    for (final sw in switches) {
      final h = sw.pressed ? 0.18 : 0.42;
      final rect = Rect.fromCenter(
        center: Offset(sw.spec.centerX, floorY - h * 0.5),
        width: sw.spec.width,
        height: h,
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = sw.pressed
              ? const Color(0xFF15803D)
              : const Color(0xFF22C55E),
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = const Color(0xFF18181B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.08,
      );
    }

    // Crisp architectural floor ink line
    canvas.drawLine(
      Offset(-halfWidth - 0.3, floorY),
      Offset(halfWidth + 0.3, floorY),
      Paint()
        ..color = const Color(0xFF18181B)
        ..strokeWidth = 0.15
        ..strokeCap = StrokeCap.round,
    );
  }
}
