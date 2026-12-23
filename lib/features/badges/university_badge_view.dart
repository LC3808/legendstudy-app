import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'university_identity_geometry.dart';

/// Independent geometric studies, not university logos or affiliation marks.
/// All have equal frame/material weight. These are OWNER/RIGHTS_REVIEW_PENDING.
const universitySymbolCandidates = {
  'yonsei': '독수리',
  'korea': '호랑이',
  'kyunghee': '사자',
  'konkuk': '황소',
  'cau': '청룡',
  'dongguk': '코끼리',
  'skku': '은행잎',
  'hanyang': '사자',
};

class UniversityBadgeView extends StatelessWidget {
  const UniversityBadgeView({
    super.key,
    required this.sourceId,
    required this.name,
    this.earned = false,
    this.size = 120,
    this.reviewStage,
  });
  final String sourceId, name;
  final bool earned;
  final UniversityVisualStage? reviewStage;
  final double size;
  @override
  Widget build(BuildContext context) {
    final inherited = UniversityIdentityPreview.of(context);
    final preview =
        reviewStage ??
        (inherited == null
            ? null
            : earned
            ? inherited
            : UniversityVisualStage.unearned);
    final stage = universityIdentityStudies.containsKey(sourceId)
        ? preview
        : null;
    return Semantics(
      image: true,
      label:
          '$name, ${universitySymbolCandidates[sourceId] ?? '논술'} 배지, ${earned ? '획득 완료' : '미획득'}${stage == null ? '' : ', 디자인 검수 Lv.${stage.index}'}',
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(
            painter: UniversityMedalPainter(
              sourceId,
              earned,
              reviewStage: stage,
            ),
          ),
        ),
      ),
    );
  }
}

class UniversityMedalPainter extends CustomPainter {
  UniversityMedalPainter(this.id, this.lit, {this.reviewStage});
  final UniversityVisualStage? reviewStage;
  final String id;
  final bool lit;
  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 200, size.height / 200);
    const center = Offset(100, 100);
    const colors = {
      'yonsei': Color(0xff63baff),
      'korea': Color(0xffe795a6),
      'kyunghee': Color(0xffd9959b),
      'konkuk': Color(0xff85d6ba),
      'cau': Color(0xff7fbaff),
      'dongguk': Color(0xffeeb17c),
      'skku': Color(0xffb9d996),
      'hanyang': Color(0xffa1afff),
    };
    final illuminated = reviewStage == null
        ? lit
        : reviewStage != UniversityVisualStage.unearned;
    final metal = illuminated
        ? (colors[id] ?? const Color(0xffb4d9e7))
        : const Color(0xff67737c);
    final bounds = Rect.fromCircle(center: center, radius: 87);
    if (illuminated) {
      c.drawCircle(
        center,
        87,
        Paint()
          ..color = metal.withValues(alpha: reviewStage == null ? .26 : .07)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    c.drawCircle(
      center,
      87,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xff202a34), Color(0xff090d13)],
        ).createShader(bounds),
    );
    final polished = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        metal,
        Color.lerp(metal, Colors.white, .85)!,
        metal.withValues(alpha: .45),
        metal,
        Colors.white,
      ],
    );
    for (final r in [87.0, 83.0, 77.5]) {
      c.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r == 87 ? (reviewStage == null ? 2.4 : 1.2) : .7
          ..shader = polished.createShader(bounds),
      );
    }
    if (reviewStage != null) {
      c.restore();
      UniversityIdentityPainter(id: id, stage: reviewStage!).paint(c, size);
      return;
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.8
      ..shader = polished.createShader(bounds);
    void poly(List<Offset> points, {bool close = false}) {
      final p = Path()..addPolygon(points, close);
      c.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
          ..color = Colors.black.withValues(alpha: .7),
      );
      c.drawPath(p, stroke);
    }

    void line(double x, double y, double xx, double yy) =>
        poly([Offset(x, y), Offset(xx, yy)]);
    void mirror(List<Offset> p, {bool close = false}) {
      poly(p, close: close);
      poly(p.map((v) => Offset(200 - v.dx, v.dy)).toList(), close: close);
    }

    // Every animal has its own silhouette and internal facet structure.
    if (id == 'yonsei') {
      mirror([
        const Offset(99, 86),
        const Offset(72, 67),
        const Offset(34, 60),
        const Offset(47, 87),
        const Offset(75, 110),
        const Offset(90, 111),
      ]);
      for (var i = 0; i < 4; i++) {
        mirror([
          Offset(42 + i * 7, 65 + i * 8),
          Offset(69 + i * 6, 80 + i * 8),
          const Offset(96, 99),
        ]);
      }
      poly([
        const Offset(93, 79),
        const Offset(104, 76),
        const Offset(114, 83),
        const Offset(104, 87),
        const Offset(110, 113),
        const Offset(100, 139),
        const Offset(89, 113),
        const Offset(93, 79),
      ], close: true);
      mirror([
        const Offset(98, 124),
        const Offset(88, 145),
        const Offset(99, 140),
      ]);
    } else if (id == 'skku') {
      final p = Path()
        ..moveTo(100, 145)
        ..lineTo(45, 86)
        ..quadraticBezierTo(49, 54, 81, 51)
        ..quadraticBezierTo(94, 51, 100, 70)
        ..quadraticBezierTo(106, 51, 120, 51)
        ..quadraticBezierTo(150, 54, 155, 86)
        ..close();
      c.drawPath(p, stroke);
      for (var i = 0; i < 11; i++) {
        final a = math.pi * 1.12 + i * math.pi * .76 / 10;
        line(100, 145, 100 + 58 * math.cos(a), 104 + 53 * math.sin(a));
      }
      line(100, 145, 106, 162);
    } else if (id == 'dongguk') {
      mirror([
        const Offset(86, 71),
        const Offset(60, 61),
        const Offset(40, 80),
        const Offset(44, 118),
        const Offset(64, 133),
        const Offset(82, 113),
      ], close: true);
      poly([
        const Offset(82, 70),
        const Offset(100, 62),
        const Offset(118, 70),
        const Offset(123, 101),
        const Offset(111, 125),
        const Offset(110, 153),
        const Offset(100, 163),
        const Offset(89, 153),
        const Offset(91, 142),
        const Offset(99, 149),
        const Offset(101, 123),
        const Offset(78, 101),
      ], close: true);
      mirror([
        const Offset(54, 77),
        const Offset(65, 113),
        const Offset(80, 92),
      ]);
      mirror([
        const Offset(77, 114),
        const Offset(80, 133),
        const Offset(89, 122),
      ]);
      line(84, 94, 90, 96);
      line(110, 96, 116, 94);
    } else if (id == 'konkuk') {
      mirror([
        const Offset(88, 78),
        const Offset(57, 76),
        const Offset(37, 53),
        const Offset(43, 85),
        const Offset(70, 98),
      ]);
      poly([
        const Offset(78, 78),
        const Offset(122, 78),
        const Offset(130, 100),
        const Offset(117, 139),
        const Offset(100, 151),
        const Offset(83, 139),
        const Offset(70, 100),
      ], close: true);
      mirror([
        const Offset(78, 91),
        const Offset(94, 111),
        const Offset(85, 131),
        const Offset(100, 136),
      ]);
      line(82, 123, 118, 123);
      line(100, 81, 100, 115);
      line(78, 104, 87, 106);
      line(113, 106, 122, 104);
    } else if (id == 'cau') {
      poly([
        const Offset(65, 145),
        const Offset(48, 121),
        const Offset(55, 96),
        const Offset(83, 85),
        const Offset(114, 106),
        const Offset(133, 103),
        const Offset(142, 86),
        const Offset(128, 70),
        const Offset(109, 72),
        const Offset(115, 54),
        const Offset(140, 55),
        const Offset(158, 75),
        const Offset(151, 109),
        const Offset(123, 126),
        const Offset(91, 111),
        const Offset(75, 116),
        const Offset(77, 133),
        const Offset(99, 146),
        const Offset(80, 154),
      ], close: true);
      poly([
        const Offset(121, 55),
        const Offset(112, 38),
        const Offset(132, 49),
        const Offset(143, 38),
        const Offset(142, 56),
      ]);
      line(134, 70, 146, 76);
      for (var i = 0; i < 6; i++) {
        poly([
          Offset(52 + i * 9, 107 - i * 2),
          Offset(59 + i * 9, 98 - i * 2),
          Offset(67 + i * 9, 109 - i * 2),
        ]);
      }
    } else if (id == 'korea' || id == 'kyunghee' || id == 'hanyang') {
      final tiger = id == 'korea';
      if (!tiger) {
        final points = List.generate(id == 'hanyang' ? 12 : 16, (i) {
          final a =
              -math.pi / 2 + i * math.pi * 2 / (id == 'hanyang' ? 12 : 16);
          final r = i.isEven ? 64.0 : 56.0;
          return center + Offset(math.cos(a) * r, math.sin(a) * r);
        });
        poly(points, close: true);
      }
      mirror([
        const Offset(78, 70),
        const Offset(64, 57),
        const Offset(62, 85),
        const Offset(72, 97),
      ]);
      poly([
        const Offset(78, 69),
        const Offset(100, 62),
        const Offset(122, 69),
        const Offset(134, 97),
        const Offset(124, 124),
        const Offset(100, 143),
        const Offset(76, 124),
        const Offset(66, 97),
      ], close: true);
      mirror([
        const Offset(75, 89),
        const Offset(91, 96),
        const Offset(80, 102),
      ]);
      poly([
        const Offset(91, 111),
        const Offset(109, 111),
        const Offset(100, 119),
      ], close: true);
      line(100, 119, 100, 130);
      mirror([const Offset(100, 130), const Offset(85, 124)]);
      if (tiger) {
        for (var i = 0; i < 3; i++) {
          mirror([
            Offset(69.0 + i, 106 + i * 8),
            Offset(83 + i * 2, 110 + i * 8),
          ]);
        }
        poly([
          const Offset(87, 70),
          const Offset(100, 87),
          const Offset(113, 70),
        ]);
        line(100, 63, 100, 80);
      }
      if (id == 'hanyang') {
        mirror([
          const Offset(45, 105),
          const Offset(63, 141),
          const Offset(100, 162),
        ]);
        line(100, 144, 100, 159);
      }
      if (id == 'kyunghee') {
        c.drawArc(
          const Rect.fromLTWH(80, 112, 40, 20),
          0,
          math.pi,
          false,
          stroke,
        );
      }
    } else {
      // Neutral book study for universities whose distinct art is not approved.
      mirror([
        const Offset(100, 78),
        const Offset(67, 65),
        const Offset(48, 70),
        const Offset(48, 130),
        const Offset(75, 128),
        const Offset(100, 142),
      ], close: true);
      for (var i = 0; i < 4; i++) {
        mirror([Offset(58, 84 + i * 10), Offset(87, 91 + i * 10)]);
      }
    }
    c.drawArc(
      bounds.deflate(3),
      -2.35,
      .7,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = lit ? Colors.white.withValues(alpha: .8) : metal,
    );
    c.restore();
  }

  @override
  bool shouldRepaint(covariant UniversityMedalPainter old) =>
      old.id != id || old.lit != lit || old.reviewStage != reviewStage;
}
