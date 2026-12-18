import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:legendstudy_app/features/meal_community/meal_repository.dart';

void main() {
  test(
    'large camera image and oversize picker PNG both fit meal media',
    () async {
      final random = Random(94);
      for (final camera in [true, false]) {
        final image = img.Image(
          width: camera ? 3846 : 1600,
          height: camera ? 3024 : 1258,
        );
        final rgb = image.toUint8List();
        for (var i = 0; i < rgb.length; i++) {
          rgb[i] = random.nextInt(256);
        }
        final input = camera
            ? img.encodeJpg(image, quality: 24, chroma: img.JpegChroma.yuv420)
            : img.encodePng(image, level: 0);
        if (!camera) expect(input.length, greaterThan(5 * 1024 * 1024));
        final bytes = await prepareMealPhoto(input);
        expect(bytes.length, lessThanOrEqualTo(5 * 1024 * 1024));
        final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
        final output = await ui.ImageDescriptor.encoded(buffer);
        expect(output.width, lessThanOrEqualTo(camera ? 1600 : 1250));
        expect(
          output.width / output.height,
          closeTo(image.width / image.height, 0.003),
        );
        output.dispose();
        buffer.dispose();
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
