import 'package:flame/extensions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cleave/core/geometry/polygon_slicer.dart';

void main() {
  group('PolygonSlicer', () {
    test('calculates exact Shoelace area and centroid of a rectangle', () {
      final rect = [
        Vector2(-2, -1),
        Vector2(2, -1),
        Vector2(2, 1),
        Vector2(-2, 1),
      ];
      expect(PolygonSlicer.area(rect), closeTo(8.0, 1e-6));
      final c = PolygonSlicer.centroid(rect);
      expect(c.x, closeTo(0.0, 1e-6));
      expect(c.y, closeTo(0.0, 1e-6));
    });

    test('slices rectangle evenly into two 50% halves', () {
      final rect = [
        Vector2(-4, -2),
        Vector2(4, -2),
        Vector2(4, 2),
        Vector2(-4, 2),
      ];
      final pieces = PolygonSlicer.slicePolygon(
        rect,
        Vector2(0, -5),
        Vector2(0, 5),
      );
      expect(pieces.length, 2);
      expect(PolygonSlicer.area(pieces[0]), closeTo(8.0, 1e-3));
      expect(PolygonSlicer.area(pieces[1]), closeTo(8.0, 1e-3));
    });

    test('slices concave L-shape and triangulates cleanly', () {
      final lShape = [
        Vector2(-4, -4),
        Vector2(4, -4),
        Vector2(4, -1),
        Vector2(-1, -1),
        Vector2(-1, 4),
        Vector2(-4, 4),
      ];
      final total = PolygonSlicer.area(lShape);
      final pieces = PolygonSlicer.slicePolygon(
        lShape,
        Vector2(-6, -2),
        Vector2(6, -2),
      );
      expect(pieces.length, 2);
      final sum = pieces.fold<double>(
        0.0,
        (acc, p) => acc + PolygonSlicer.area(p),
      );
      expect(sum, closeTo(total, 1e-2));
      for (final p in pieces) {
        final tris = PolygonSlicer.triangulate(p);
        expect(tris, isNotEmpty);
      }
    });
  });
}
