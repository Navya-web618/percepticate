import 'dart:ui';
import 'package:flame_forge2d/flame_forge2d.dart';
import '../../core/geometry/polygon_slicer.dart';

enum BodyKind { sliceable, steel, core }

class SliceablePolygonBody extends BodyComponent {
  final List<Vector2> localVertices;
  final Vector2 initialPosition;
  final double initialAngle;
  final Vector2 initialLinearVelocity;
  final double initialAngularVelocity;
  final bool startsStatic;
  final BodyKind kind;
  final Color fillColor;
  final Color strokeColor;

  late final double polygonArea;

  SliceablePolygonBody({
    required List<Vector2> vertices,
    required this.initialPosition,
    this.initialAngle = 0.0,
    Vector2? initialLinearVelocity,
    this.initialAngularVelocity = 0.0,
    this.startsStatic = false,
    this.kind = BodyKind.sliceable,
    this.fillColor = const Color(0xFFD95D39),
    this.strokeColor = const Color(0xFF18181B),
  })  : localVertices = PolygonSlicer.normalizeCCW(vertices),
        initialLinearVelocity = initialLinearVelocity ?? Vector2.zero() {
    polygonArea = PolygonSlicer.area(localVertices);
  }

  @override
  Body createBody() {
    final bodyDef = BodyDef(
      type: (startsStatic || kind == BodyKind.steel)
          ? BodyType.static
          : BodyType.dynamic,
      position: initialPosition.clone(),
      angle: initialAngle,
      linearVelocity: initialLinearVelocity.clone(),
      angularVelocity: initialAngularVelocity,
      linearDamping: 0.1,
      angularDamping: 0.16,
    );

    final createdBody = world.createBody(bodyDef);
    final triangles = PolygonSlicer.triangulate(localVertices);

    for (final tri in triangles) {
      final shape = PolygonShape()..set(tri);
      final fixtureDef = FixtureDef(
        shape,
        density: kind == BodyKind.core ? 1.1 : 1.5,
        friction: kind == BodyKind.steel ? 0.12 : 0.45,
        restitution: 0.2,
      );
      createdBody.createFixture(fixtureDef);
    }

    return createdBody;
  }

  Vector2 toLocal(Vector2 worldPoint) => body.getLocalPoint(worldPoint);

  Vector2 toWorld(Vector2 localPoint) => body.getWorldPoint(localPoint);

  List<SliceablePolygonBody> trySlice(
    Vector2 worldA,
    Vector2 worldB, {
    required List<Color> palette,
    int colorOffset = 0,
  }) {
    if (kind != BodyKind.sliceable) return [];

    final localA = toLocal(worldA);
    final localB = toLocal(worldB);

    final pieces = PolygonSlicer.slicePolygon(localVertices, localA, localB);
    if (pieces.length < 2) return [];

    final cutDir = worldB - worldA;
    final cutNormal = cutDir.length2 > 1e-6
        ? (Vector2(-cutDir.y, cutDir.x)..normalize())
        : Vector2(0, -1);

    final result = <SliceablePolygonBody>[];
    for (int i = 0; i < pieces.length; i++) {
      final piece = pieces[i];
      final localCentroid = PolygonSlicer.centroid(piece);
      final centered = piece.map((v) => v - localCentroid).toList();
      final worldPos = toWorld(localCentroid);

      final sideSign = (worldPos - worldA).dot(cutNormal) >= 0 ? 1.0 : -1.0;
      final popVelocity = body.linearVelocity + cutNormal * (sideSign * 1.35);

      result.add(
        SliceablePolygonBody(
          vertices: centered,
          initialPosition: worldPos,
          initialAngle: body.angle,
          initialLinearVelocity: popVelocity,
          initialAngularVelocity: body.angularVelocity + sideSign * 0.45,
          startsStatic: false,
          kind: BodyKind.sliceable,
          fillColor: palette[(colorOffset + i) % palette.length],
          strokeColor: const Color(0xFF18181B),
        ),
      );
    }
    return result;
  }

  @override
  void render(Canvas canvas) {
    if (localVertices.length < 3) return;

    final path = Path()..moveTo(localVertices.first.x, localVertices.first.y);
    for (int i = 1; i < localVertices.length; i++) {
      path.lineTo(localVertices[i].x, localVertices[i].y);
    }
    path.close();

    // Subtle hard offset shadow for tactile paper/block depth
    canvas.save();
    canvas.translate(0.16, 0.16);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x2418181B)
        ..style = PaintingStyle.fill,
    );
    canvas.restore();

    canvas.drawPath(
      path,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = strokeColor
        ..strokeWidth = 0.09
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );

    if (kind == BodyKind.sliceable &&
        isLoaded &&
        body.bodyType == BodyType.static) {
      canvas.drawCircle(
        Offset.zero,
        0.16,
        Paint()..color = const Color(0xFFFAF6EE),
      );
      canvas.drawCircle(
        Offset.zero,
        0.16,
        Paint()
          ..color = const Color(0xFF18181B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.07,
      );
    }
  }
}
