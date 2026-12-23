import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Review-only visual stages. These are NOT award thresholds or server states.
enum UniversityVisualStage { unearned, challenge, exploration, achievement }

const universityIdentityStudies = {
  'yonsei': ('연세대학교', '천지의 날개'),
  'korea': ('고려대학교', '수호의 결'),
  'skku': ('성균관대학교', '네 빛의 행단'),
  'kyunghee': ('경희대학교', '평화의 나선'),
};

/// Opt-in preview, deliberately absent from production routing/award parsing.
class UniversityIdentityPreview extends InheritedWidget {
  const UniversityIdentityPreview({
    super.key,
    required super.child,
    this.stage = UniversityVisualStage.achievement,
  });
  final UniversityVisualStage stage;
  static UniversityVisualStage? of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<UniversityIdentityPreview>()
      ?.stage;
  @override
  bool updateShouldNotify(UniversityIdentityPreview oldWidget) =>
      oldWidget.stage != stage;
}

/// Unit canvas 200×200. Immutable cached modules share the same core at Lv1–3.
/// Symbol provenance/extraction is documented in the existing activation Wiki.
class UniversityIdentityGeometry {
  UniversityIdentityGeometry._(this.plates, this.lines);
  final List<Path> plates;
  final List<Path> lines;
  static final Map<String, UniversityIdentityGeometry> _cache = {};
  static UniversityIdentityGeometry forStage(
    String id,
    UniversityVisualStage stage,
  ) {
    if (!universityIdentityStudies.containsKey(id)) {
      throw ArgumentError.value(id, 'id', 'No approved representative study');
    }
    final level = math.max(1, stage.index);
    return _cache.putIfAbsent('$id:$level', () => _build(id, level));
  }

  static UniversityIdentityGeometry _build(String id, int level) {
    final plates = <Path>[];
    final lines = <Path>[];
    void pair(Path p) {
      plates.add(p);
      plates.add(
        p
            .transform(Matrix4.diagonal3Values(-1, 1, 1).storage)
            .shift(const Offset(200, 0)),
      );
    }

    Path polygon(List<Offset> points) => Path()..addPolygon(points, true);
    if (id == 'yonsei') {
      // The statue's broad span + sky circle / earth line / human chevron.
      // Deliberately no face, beak, talons, feathers or copied crest.
      pair(
        Path()
          ..moveTo(96, 94)
          ..lineTo(38, 62)
          ..cubicTo(49, 89, 63, 102, 85, 108)
          ..lineTo(95, 101)
          ..cubicTo(75, 94, 62, 86, 53, 78)
          ..lineTo(96, 99)
          ..close(),
      );
      plates.add(Path()..addOval(const Rect.fromLTWH(94, 58, 12, 12)));
      if (level >= 2) {
        pair(
          polygon(const [
            Offset(96, 108),
            Offset(100, 115),
            Offset(84, 145),
            Offset(75, 145),
          ]),
        );
        pair(
          Path()
            ..moveTo(41, 97)
            ..quadraticBezierTo(61, 116, 81, 119)
            ..lineTo(86, 111)
            ..quadraticBezierTo(60, 108, 41, 97)
            ..close(),
        );
      }
      if (level >= 3) {
        // Two complementary spans settle into a shared horizon, not a crown.
        pair(
          Path()
            ..moveTo(55, 132)
            ..lineTo(71, 148)
            ..lineTo(56, 148)
            ..lineTo(48, 140)
            ..close(),
        );
        plates.add(
          Path()..addRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(63, 154, 74, 3),
              const Radius.circular(1.5),
            ),
          ),
        );
        lines.add(
          Path()
            ..moveTo(57, 57)
            ..quadraticBezierTo(100, 39, 143, 57),
        );
      }
    } else if (id == 'korea') {
      // Education/protection shield is the core; tiger stripes become portals.
      pair(
        Path()
          ..moveTo(95, 53)
          ..lineTo(67, 62)
          ..lineTo(64, 103)
          ..quadraticBezierTo(64, 127, 96, 151)
          ..lineTo(96, 141)
          ..quadraticBezierTo(73, 122, 73, 104)
          ..lineTo(76, 68)
          ..lineTo(95, 61)
          ..close(),
      );
      plates.add(
        polygon(const [
          Offset(96, 69),
          Offset(104, 69),
          Offset(104, 110),
          Offset(100, 118),
          Offset(96, 110),
        ]),
      );
      if (level >= 2) {
        pair(
          polygon(const [
            Offset(78, 78),
            Offset(92, 84),
            Offset(92, 93),
            Offset(77, 86),
          ]),
        );
        pair(
          polygon(const [
            Offset(78, 99),
            Offset(92, 105),
            Offset(92, 113),
            Offset(79, 108),
          ]),
        );
      }
      if (level >= 3) {
        pair(
          Path()
            ..moveTo(80, 117)
            ..lineTo(94, 121)
            ..lineTo(98, 136)
            ..quadraticBezierTo(86, 127, 80, 117)
            ..close(),
        );
        plates.add(
          Path()..addRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(94, 55, 12, 3),
              const Radius.circular(1),
            ),
          ),
        );
        // A thin incised border closes the protective enclosure.
        lines.add(
          Path()
            ..moveTo(100, 45)
            ..lineTo(59, 58)
            ..lineTo(57, 102)
            ..cubicTo(57, 130, 80, 149, 100, 161)
            ..cubicTo(120, 149, 143, 130, 143, 102)
            ..lineTo(141, 58)
            ..close(),
        );
      }
    } else if (id == 'skku') {
      // Ginkgo cleft + four light channels; S-shaped stem is independent of UI.
      pair(
        Path()
          ..moveTo(98, 131)
          ..cubicTo(78, 111, 61, 94, 44, 86)
          ..cubicTo(43, 66, 65, 49, 90, 49)
          ..lineTo(98, 70)
          ..lineTo(93, 76)
          ..cubicTo(82, 62, 64, 66, 55, 86)
          ..cubicTo(71, 96, 85, 114, 98, 131)
          ..close(),
      );
      plates.add(
        Path()
          ..moveTo(97, 129)
          ..cubicTo(104, 139, 114, 139, 113, 150)
          ..cubicTo(112, 160, 102, 162, 96, 157)
          ..lineTo(100, 153)
          ..cubicTo(106, 157, 110, 149, 104, 144)
          ..cubicTo(99, 141, 93, 137, 97, 129)
          ..close(),
      );
      if (level >= 2) {
        // Four distinct sectors, not a dense generic fan of decorative rays.
        pair(
          Path()
            ..moveTo(96, 123)
            ..cubicTo(82, 105, 73, 88, 71, 78)
            ..lineTo(78, 79)
            ..cubicTo(80, 94, 86, 109, 96, 123)
            ..close(),
        );
        pair(
          Path()
            ..moveTo(98, 121)
            ..cubicTo(90, 105, 87, 91, 88, 82)
            ..lineTo(94, 86)
            ..cubicTo(94, 99, 96, 113, 98, 121)
            ..close(),
        );
      }
      if (level >= 3) {
        pair(
          Path()
            ..moveTo(42, 85)
            ..cubicTo(57, 110, 75, 125, 92, 132)
            ..lineTo(86, 138)
            ..cubicTo(64, 127, 49, 109, 42, 85)
            ..close(),
        );
        lines.add(
          Path()
            ..moveTo(39, 79)
            ..cubicTo(43, 54, 70, 38, 92, 43)
            ..lineTo(100, 61)
            ..lineTo(108, 43)
            ..cubicTo(130, 38, 157, 54, 161, 79),
        );
      }
    } else {
      // KHU's side-facing smiling lion / torch / dove → open spiral, not
      // Hanyang's frontal architectural lion. No shared animal-face template.
      plates.add(
        Path()
          ..moveTo(105, 53)
          ..cubicTo(82, 48, 64, 61, 63, 80)
          ..lineTo(52, 91)
          ..quadraticBezierTo(61, 100, 74, 96)
          ..cubicTo(86, 89, 89, 76, 105, 73)
          ..lineTo(110, 66)
          ..cubicTo(94, 65, 84, 73, 80, 82)
          ..lineTo(72, 84)
          ..cubicTo(72, 69, 85, 59, 105, 61)
          ..close(),
      );
      // An open lower crescent gives the core a quiet, smiling profile.
      plates.add(
        Path()
          ..moveTo(59, 104)
          ..quadraticBezierTo(75, 112, 89, 99)
          ..cubicTo(87, 116, 76, 122, 65, 120)
          ..close(),
      );
      if (level >= 2) {
        plates.add(
          Path()
            ..moveTo(113, 53)
            ..cubicTo(141, 55, 155, 74, 151, 93)
            ..cubicTo(140, 84, 118, 85, 105, 101)
            ..cubicTo(109, 80, 133, 74, 142, 79)
            ..cubicTo(137, 68, 125, 61, 113, 61)
            ..close(),
        );
        plates.add(
          Path()
            ..moveTo(93, 111)
            ..cubicTo(110, 94, 137, 92, 147, 105)
            ..cubicTo(143, 124, 126, 136, 114, 141)
            ..cubicTo(121, 128, 132, 116, 137, 110)
            ..cubicTo(124, 103, 109, 105, 93, 119)
            ..close(),
        );
      }
      if (level >= 3) {
        // Dove-like open wing returns the spiral to the shared core.
        plates.add(
          Path()
            ..moveTo(91, 123)
            ..cubicTo(78, 140, 86, 155, 105, 160)
            ..cubicTo(98, 147, 102, 133, 111, 123)
            ..cubicTo(108, 144, 113, 151, 124, 152)
            ..cubicTo(110, 169, 80, 169, 76, 147)
            ..cubicTo(74, 135, 81, 126, 91, 123)
            ..close(),
        );
        lines.add(
          Path()
            ..moveTo(116, 45)
            ..cubicTo(147, 49, 165, 71, 160, 95),
        );
      }
    }
    return UniversityIdentityGeometry._(
      List.unmodifiable(plates),
      List.unmodifiable(lines),
    );
  }
}

/// Symbol only. The existing medal painter remains responsible for the frame.
class UniversityIdentityPainter extends CustomPainter {
  UniversityIdentityPainter({
    required this.id,
    required this.stage,
    this.monochrome = false,
  });
  final String id;
  final UniversityVisualStage stage;
  final bool monochrome;
  static const tints = {
    'yonsei': Color(0xff8bcaff),
    'korea': Color(0xffe68a9c),
    'skku': Color(0xffb2d977),
    'kyunghee': Color(0xffec9b8f),
  };
  @override
  void paint(Canvas canvas, Size size) {
    final g = UniversityIdentityGeometry.forStage(id, stage);
    final lit = stage != UniversityVisualStage.unearned;
    final tint = lit ? tints[id]! : const Color(0xff76838c);
    canvas.save();
    canvas.scale(size.width / 200, size.height / 200);
    final fill = Paint()
      ..color = monochrome
          ? Colors.white
          : tint.withValues(alpha: lit ? .24 : .13);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..strokeWidth = size.width <= 64 ? 2.4 : 1.8
      ..color = monochrome ? Colors.white : tint;
    if (!monochrome && lit) {
      edge.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.white, tint, tint.withValues(alpha: .65), Colors.white],
      ).createShader(const Rect.fromLTWH(38, 45, 125, 120));
    }
    for (final p in g.plates) {
      canvas.drawPath(p, fill);
      if (!monochrome) {
        if (lit) {
          canvas.drawPath(
            p,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5
              ..color = tint.withValues(alpha: .28)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
          );
        }
        canvas.drawPath(p, edge);
      }
    }
    for (final p in g.lines) {
      canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = monochrome ? Colors.white : tint.withValues(alpha: .7),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(UniversityIdentityPainter oldDelegate) =>
      oldDelegate.id != id ||
      oldDelegate.stage != stage ||
      oldDelegate.monochrome != monochrome;
}
