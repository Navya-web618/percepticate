import 'dart:math' as math;
import 'dart:ui';
import 'package:flame/components.dart';

/// Geometric ink & chip burst along a valid slice seam.
class CutFlashEffect extends Component {
  final Vector2 start;
  final Vector2 end;
  double _elapsed = 0.0;
  static const double _duration = 0.32;

  late final List<_ChipParticle> _chips;

  CutFlashEffect({required this.start, required this.end}) {
    final rng = math.Random();
    final dir = end - start;
    _chips = List.generate(12, (_) {
      final t = rng.nextDouble();
      final pos = start + dir * t;
      final angle = rng.nextDouble() * math.pi * 2;
      final speed = 1.8 + rng.nextDouble() * 4.5;
      return _ChipParticle(
        pos: pos,
        vel: Vector2(math.cos(angle) * speed, math.sin(angle) * speed),
        size: 0.10 + rng.nextDouble() * 0.10,
        rotation: rng.nextDouble() * math.pi,
      );
    });
  }

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    for (final c in _chips) {
      c.pos += c.vel * dt;
      c.vel.y += 12.0 * dt;
      c.rotation += 6.0 * dt;
    }
    if (_elapsed >= _duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final alpha = (1.0 - (_elapsed / _duration)).clamp(0.0, 1.0);
    canvas.drawLine(
      start.toOffset(),
      end.toOffset(),
      Paint()
        ..color = const Color(0xFF18181B).withOpacity(alpha)
        ..strokeWidth = 0.09 * alpha
        ..strokeCap = StrokeCap.round,
    );

    final chipPaint = Paint()..color = const Color(0xFF18181B).withOpacity(alpha);
    for (final c in _chips) {
      canvas.save();
      canvas.translate(c.pos.x, c.pos.y);
      canvas.rotate(c.rotation);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: c.size, height: c.size),
        chipPaint,
      );
      canvas.restore();
    }
  }
}

class _ChipParticle {
  Vector2 pos;
  Vector2 vel;
  final double size;
  double rotation;

  _ChipParticle({
    required this.pos,
    required this.vel,
    required this.size,
    required this.rotation,
  });
}
