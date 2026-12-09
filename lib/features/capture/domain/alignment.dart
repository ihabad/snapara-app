import 'dart:math' as math;
import 'dart:ui';

typedef PoseAnchor = ({Offset position, double confidence});

/// A bounded similarity transform from two provided anchors. Failed or
/// uncertain inference returns null so the caller keeps manual framing.
final class PhotoAlignment {
  const PhotoAlignment._(this.scale, this.radians, this.translation);
  final double scale;
  final double radians;
  final Offset translation;

  static PhotoAlignment? estimate(
    (PoseAnchor, PoseAnchor) source,
    (PoseAnchor, PoseAnchor) target,
  ) {
    for (final point in [source.$1, source.$2, target.$1, target.$2]) {
      final (x, y) = (point.position.dx, point.position.dy);
      if (!x.isFinite ||
          !y.isFinite ||
          x < 0 ||
          x > 1 ||
          y < 0 ||
          y > 1 ||
          !point.confidence.isFinite ||
          point.confidence < .7 ||
          point.confidence > 1) {
        return null;
      }
    }
    final a = source.$2.position - source.$1.position;
    final b = target.$2.position - target.$1.position;
    if (a.distance < .06 || b.distance < .06) return null;
    final scale = b.distance / a.distance;
    final angle = math.atan2(
      a.dx * b.dy - a.dy * b.dx,
      a.dx * b.dx + a.dy * b.dy,
    );
    if (scale < .75 || scale > 1.3 || angle.abs() > math.pi / 10) return null;
    final rotation = PhotoAlignment._(scale, angle, Offset.zero);
    final translation = target.$1.position - rotation.apply(source.$1.position);
    if (translation.distance > .4) return null;
    return PhotoAlignment._(scale, angle, translation);
  }

  Offset apply(Offset point) {
    final c = math.cos(radians);
    final s = math.sin(radians);
    return Offset(c * point.dx - s * point.dy, s * point.dx + c * point.dy) *
            scale +
        translation;
  }
}
