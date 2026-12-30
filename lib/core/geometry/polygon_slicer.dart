import 'dart:math' as math;
import 'package:flame/extensions.dart';

/// Pure 2D computational geometry utilities for CLEAVE:
/// - Shoelace signed area and centroid calculation
/// - Arbitrary simple polygon splitting along a line segment
/// - Ear-clipping triangulation into CCW triangles for Forge2D fixtures
class PolygonSlicer {
  static const double _eps = 1e-6;
  static const double minPolygonArea = 0.08;

  /// Signed area via the Shoelace formula.
  /// Positive = counter-clockwise (CCW), negative = clockwise (CW).
  static double signedArea(List<Vector2> poly) {
    if (poly.length < 3) return 0.0;
    double sum = 0.0;
    for (int i = 0; i < poly.length; i++) {
      final a = poly[i];
      final b = poly[(i + 1) % poly.length];
      sum += (a.x * b.y) - (b.x * a.y);
    }
    return sum * 0.5;
  }

  /// Unsigned polygon area.
  static double area(List<Vector2> poly) => signedArea(poly).abs();

  /// Exact 2D centroid of a simple polygon via the Shoelace formula.
  static Vector2 centroid(List<Vector2> poly) {
    final sArea = signedArea(poly);
    if (sArea.abs() < _eps) {
      if (poly.isEmpty) return Vector2.zero();
      final sum = Vector2.zero();
      for (final p in poly) {
        sum.add(p);
      }
      return sum / poly.length.toDouble();
    }

    double cx = 0.0;
    double cy = 0.0;
    for (int i = 0; i < poly.length; i++) {
      final a = poly[i];
      final b = poly[(i + 1) % poly.length];
      final cross = (a.x * b.y) - (b.x * a.y);
      cx += (a.x + b.x) * cross;
      cy += (a.y + b.y) * cross;
    }
    final factor = 1.0 / (6.0 * sArea);
    return Vector2(cx * factor, cy * factor);
  }

  /// Returns vertices ordered counter-clockwise with near-duplicate vertices removed.
  static List<Vector2> normalizeCCW(List<Vector2> poly) {
    final cleaned = <Vector2>[];
    for (final p in poly) {
      if (cleaned.isEmpty || (cleaned.last - p).length2 > 1e-8) {
        cleaned.add(p.clone());
      }
    }
    if (cleaned.length > 2 && (cleaned.first - cleaned.last).length2 < 1e-8) {
      cleaned.removeLast();
    }
    if (cleaned.length < 3) return cleaned;
    if (signedArea(cleaned) < 0) {
      return cleaned.reversed.toList();
    }
    return cleaned;
  }

  /// Ray-casting point-in-polygon check.
  static bool pointInPolygon(Vector2 p, List<Vector2> poly) {
    bool inside = false;
    for (int i = 0, j = poly.length - 1; i < poly.length; j = i++) {
      final pi = poly[i];
      final pj = poly[j];
      final intersects = ((pi.y > p.y) != (pj.y > p.y)) &&
          (p.x < (pj.x - pi.x) * (p.y - pi.y) / ((pj.y - pi.y) + _eps) + pi.x);
      if (intersects) inside = !inside;
    }
    return inside;
  }

  /// Slices [poly] using cut segment [lineA] -> [lineB] in the same coordinate space.
  /// Returns empty list if the cut does not cleanly cross the polygon (e.g. starts/ends inside).
  static List<List<Vector2>> slicePolygon(
    List<Vector2> poly,
    Vector2 lineA,
    Vector2 lineB, {
    int depth = 0,
  }) {
    if (depth > 12 || poly.length < 3) return [];
    final ccw = normalizeCCW(poly);
    if (ccw.length < 3 || area(ccw) < minPolygonArea) return [];

    // Quick reject: polygon must strictly span both sides of the cut line.
    final lineDir = lineB - lineA;
    final lineLen = lineDir.length;
    if (lineLen < 1e-6) return [];
    final invLen = 1.0 / lineLen;

    bool hasPos = false;
    bool hasNeg = false;
    for (final v in ccw) {
      final sd = ((lineDir.x * (v.y - lineA.y)) - (lineDir.y * (v.x - lineA.x))) * invLen;
      if (sd > _eps) hasPos = true;
      if (sd < -_eps) hasNeg = true;
    }
    if (!hasPos || !hasNeg) return [];

    // Require both cut endpoints to be outside the polygon for a clean slice.
    if (pointInPolygon(lineA, ccw) || pointInPolygon(lineB, ccw)) {
      return [];
    }

    final hits = findCrossings(ccw, lineA, lineB);
    if (hits.length < 2) return [];

    // Sort intersections along the cut ray lineA -> lineB.
    hits.sort((a, b) => a.tLine.compareTo(b.tLine));

    // Pair the first entry/exit chord inside the polygon.
    final first = hits[0];
    final second = hits[1];
    if ((first.point - second.point).length < 1e-4) {
      return [];
    }

    final splitPolys = _splitAtTwoHits(ccw, first, second);
    if (splitPolys.length < 2) return [];
    if (hits.length == 2) return splitPolys;

    // Recursively process resulting polygons when a concave shape was crossed >2 times.
    final results = <List<Vector2>>[];
    for (final piece in splitPolys) {
      if (area(piece) < minPolygonArea) continue;
      final sub = slicePolygon(piece, lineA, lineB, depth: depth + 1);
      if (sub.isNotEmpty) {
        results.addAll(sub);
      } else {
        results.add(piece);
      }
    }
    return results.length >= 2 ? results : [];
  }

  static List<SegmentHit> findCrossings(
    List<Vector2> poly,
    Vector2 lineA,
    Vector2 lineB,
  ) {
    final hits = <SegmentHit>[];
    final segDir = lineB - lineA;
    final segLen2 = segDir.length2;
    if (segLen2 < 1e-10) return hits;
    final segLen = math.sqrt(segLen2);

    double signedDist(Vector2 p) =>
        ((segDir.x * (p.y - lineA.y)) - (segDir.y * (p.x - lineA.x))) / segLen;

    double lineParam(Vector2 p) => (p - lineA).dot(segDir) / segLen2;

    final n = poly.length;
    for (int i = 0; i < n; i++) {
      final p1 = poly[i];
      final p2 = poly[(i + 1) % n];
      final s1 = signedDist(p1);
      final s2 = signedDist(p2);

      // Ignore edges starting on the line; we handle zero-runs from the entering edge.
      if (s1.abs() <= _eps) continue;

      if ((s1 > _eps && s2 < -_eps) || (s1 < -_eps && s2 > _eps)) {
        final tEdge = s1 / (s1 - s2);
        final pt = p1 + (p2 - p1) * tEdge;
        final tLine = lineParam(pt);
        if (tLine >= 0.0 && tLine <= 1.0) {
          hits.add(SegmentHit(
            edgeIndex: i,
            tLine: tLine,
            tEdge: tEdge,
            point: pt,
          ));
        }
      } else if (s2.abs() <= _eps) {
        // Walk past any vertices lying on the cut line to distinguish crossing vs tangent touch.
        int k = (i + 2) % n;
        int steps = 0;
        double sk = 0.0;
        while (steps < n) {
          sk = signedDist(poly[k]);
          if (sk.abs() > _eps) break;
          k = (k + 1) % n;
          steps++;
        }
        if (s1 * sk < 0.0) {
          final tLine = lineParam(p2);
          if (tLine >= 0.0 && tLine <= 1.0) {
            hits.add(SegmentHit(
              edgeIndex: i,
              tLine: tLine,
              tEdge: 1.0,
              point: p2.clone(),
            ));
          }
        }
      }
    }
    return hits;
  }

  static List<List<Vector2>> _splitAtTwoHits(
    List<Vector2> poly,
    SegmentHit h1,
    SegmentHit h2,
  ) {
    // Order by traversal index around the polygon ring.
    final first = (h1.edgeIndex < h2.edgeIndex ||
            (h1.edgeIndex == h2.edgeIndex && h1.tEdge <= h2.tEdge))
        ? h1
        : h2;
    final second = identical(first, h1) ? h2 : h1;

    final polyA = <Vector2>[first.point.clone()];
    int idx = (first.edgeIndex + 1) % poly.length;
    int safety = 0;
    while (idx != (second.edgeIndex + 1) % poly.length && safety <= poly.length) {
      polyA.add(poly[idx].clone());
      idx = (idx + 1) % poly.length;
      safety++;
    }
    polyA.add(second.point.clone());

    final polyB = <Vector2>[second.point.clone()];
    idx = (second.edgeIndex + 1) % poly.length;
    safety = 0;
    while (idx != (first.edgeIndex + 1) % poly.length && safety <= poly.length) {
      polyB.add(poly[idx].clone());
      idx = (idx + 1) % poly.length;
      safety++;
    }
    polyB.add(first.point.clone());

    final normA = normalizeCCW(polyA);
    final normB = normalizeCCW(polyB);
    final out = <List<Vector2>>[];
    if (normA.length >= 3 && area(normA) >= minPolygonArea) out.add(normA);
    if (normB.length >= 3 && area(normB) >= minPolygonArea) out.add(normB);
    return out;
  }

  /// Ear-clipping triangulation for any simple CCW polygon (convex or concave).
  /// Produces valid convex CCW triangles compatible with Box2D / Forge2D fixtures.
  static List<List<Vector2>> triangulate(List<Vector2> poly) {
    final vertices = normalizeCCW(poly);
    if (vertices.length < 3) return [];
    if (vertices.length == 3) return [vertices];

    final triangles = <List<Vector2>>[];
    final indices = List<int>.generate(vertices.length, (i) => i);

    int guard = 0;
    while (indices.length > 3 && guard < vertices.length * vertices.length) {
      guard++;
      bool earFound = false;

      for (int i = 0; i < indices.length; i++) {
        final prevIdx = indices[(i - 1 + indices.length) % indices.length];
        final currIdx = indices[i];
        final nextIdx = indices[(i + 1) % indices.length];

        final a = vertices[prevIdx];
        final b = vertices[currIdx];
        final c = vertices[nextIdx];

        if (!_isConvexVertex(a, b, c)) continue;

        bool containsOther = false;
        for (int j = 0; j < indices.length; j++) {
          final checkIdx = indices[j];
          if (checkIdx == prevIdx || checkIdx == currIdx || checkIdx == nextIdx) {
            continue;
          }
          if (_pointInTriangle(vertices[checkIdx], a, b, c)) {
            containsOther = true;
            break;
          }
        }
        if (containsOther) continue;

        final tri = [a.clone(), b.clone(), c.clone()];
        if (area(tri) > 1e-6) {
          triangles.add(tri);
        }
        indices.removeAt(i);
        earFound = true;
        break;
      }

      if (!earFound) break;
    }

    if (indices.length == 3) {
      final tri = [
        vertices[indices[0]].clone(),
        vertices[indices[1]].clone(),
        vertices[indices[2]].clone(),
      ];
      if (area(tri) > 1e-6) {
        triangles.add(tri);
      }
    }
    return triangles;
  }

  static bool _isConvexVertex(Vector2 a, Vector2 b, Vector2 c) {
    return ((b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)) > 1e-8;
  }

  static bool _pointInTriangle(Vector2 p, Vector2 a, Vector2 b, Vector2 c) {
    final c1 = (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x);
    final c2 = (c.x - b.x) * (p.y - b.y) - (c.y - b.y) * (p.x - b.x);
    final c3 = (a.x - c.x) * (p.y - c.y) - (a.y - c.y) * (p.x - c.x);
    return c1 >= -1e-7 && c2 >= -1e-7 && c3 >= -1e-7;
  }

  /// Generates a clean centered polygon for procedural / endless levels.
  static List<Vector2> regularOrIrregularPolygon({
    required int sides,
    required double radius,
    required math.Random rng,
  }) {
    final pts = <Vector2>[];
    for (int i = 0; i < sides; i++) {
      final angle = (2 * math.pi * i) / sides;
      final r = radius * (0.65 + rng.nextDouble() * 0.55);
      pts.add(Vector2(math.cos(angle) * r, math.sin(angle) * r));
    }
    final center = centroid(pts);
    return normalizeCCW(pts.map((p) => p - center).toList());
  }
}

class SegmentHit {
  final int edgeIndex;
  final double tLine;
  final double tEdge;
  final Vector2 point;

  SegmentHit({
    required this.edgeIndex,
    required this.tLine,
    required this.tEdge,
    required this.point,
  });
}
