// Pixel comparison against the design references (design/reference/*.png).
//
// The references are the prototype rendered by tool/design/render_refs.js
// with test/pixel/fonts/NotoSansJP.ttf; the app is rendered here with the
// same font at the same size, then compared pixel by pixel.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';

const fontFile = 'test/pixel/fonts/NotoSansJP.ttf';

/// A pixel counts as different when any channel differs by more than this
/// from every reference pixel within [shiftTolerance] (Chebyshev distance).
/// Together they absorb anti-aliasing and the sub-pixel glyph placement that
/// differs between Chromium and Flutter, while a misplaced, missing or
/// wrongly coloured element still counts.
const channelTolerance = 24;
const shiftTolerance = 1;

Future<void> loadPixelFonts() async {
  final bytes = ByteData.sublistView(File(fontFile).readAsBytesSync());
  for (final family in const [
    'Roboto',
    '.SF Pro Text',
    '.SF UI Text',
    '.SF Pro Display',
    'Noto Sans JP',
    'Hiragino Sans',
    'NotoSansJP',
  ]) {
    await (FontLoader(family)..addFont(Future.value(bytes))).load();
  }
  final icons = File(
    '${Platform.environment['FLUTTER_ROOT'] ?? _flutterRoot()}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    await (FontLoader(
          'MaterialIcons',
        )..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync()))))
        .load();
  }
}

String _flutterRoot() {
  // flutter_tester runs from <flutter>/bin/cache/artifacts/engine/<platform>/.
  final exe = File(Platform.resolvedExecutable).absolute.path;
  final i = exe.indexOf('/bin/cache/');
  return i < 0 ? '' : exe.substring(0, i);
}

/// Size of a reference image, which is the size the screen is pumped at.
Size referenceSize(String name) {
  final b = File('design/reference/$name.png').readAsBytesSync();
  // PNG IHDR: width and height, big endian, at bytes 16..23.
  final d = ByteData.sublistView(b);
  return Size(d.getUint32(16).toDouble(), d.getUint32(20).toDouble());
}

class PixelResult {
  PixelResult(this.diffRatio, this.width, this.height);
  final double diffRatio;
  final int width, height;
  String get percent => '${(diffRatio * 100).toStringAsFixed(2)}%';
}

/// Captures what is on screen, compares it with design/reference/[name].png
/// and writes build/pixel/[name].app.png and [name].diff.png.
Future<PixelResult> compareWithReference(WidgetTester t, String name) async {
  final size = referenceSize(name);
  final w = size.width.toInt(), h = size.height.toInt();
  final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
  final result = await t.runAsync(() async {
    final appImage = await layer.toImage(
      Rect.fromLTWH(0, 0, size.width, size.height),
    );
    final app = (await appImage.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    ))!;
    final codec = await ui.instantiateImageCodec(
      File('design/reference/$name.png').readAsBytesSync(),
    );
    final refImage = (await codec.getNextFrame()).image;
    final ref = (await refImage.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    ))!;

    final diff = Uint8List(w * h * 4);
    var bad = 0;
    for (var i = 0; i < w * h; i++) {
      final o = i * 4;
      final x = i % w, y = i ~/ w;
      var best = 1 << 30;
      for (
        var dy = -shiftTolerance;
        dy <= shiftTolerance && best > channelTolerance;
        dy++
      ) {
        final yy = y + dy;
        if (yy < 0 || yy >= h) continue;
        for (var dx = -shiftTolerance; dx <= shiftTolerance; dx++) {
          final xx = x + dx;
          if (xx < 0 || xx >= w) continue;
          final r = (yy * w + xx) * 4;
          var m = 0;
          for (var c = 0; c < 3; c++) {
            final d = (app.getUint8(o + c) - ref.getUint8(r + c)).abs();
            if (d > m) m = d;
          }
          if (m < best) best = m;
          if (best <= channelTolerance) break;
        }
      }
      if (best > channelTolerance) {
        bad++;
        diff[o] = 255;
        diff[o + 3] = 255;
      } else {
        // Faded reference so the red marks have context.
        final g =
            200 +
            (ref.getUint8(o) + ref.getUint8(o + 1) + ref.getUint8(o + 2)) ~/ 15;
        diff[o] = diff[o + 1] = diff[o + 2] = g > 255 ? 255 : g;
        diff[o + 3] = 255;
      }
    }
    final out = Directory('build/pixel')..createSync(recursive: true);
    File('${out.path}/$name.app.png').writeAsBytesSync(
      (await appImage.toByteData(format: ui.ImageByteFormat.png))!.buffer
          .asUint8List(),
    );
    final diffImage = await _fromPixels(diff, w, h);
    File('${out.path}/$name.diff.png').writeAsBytesSync(
      (await diffImage.toByteData(format: ui.ImageByteFormat.png))!.buffer
          .asUint8List(),
    );
    return PixelResult(bad / (w * h), w, h);
  });
  return result!;
}

Future<ui.Image> _fromPixels(Uint8List px, int w, int h) {
  final done = <ui.Image>[];
  return Future(() async {
    ui.decodeImageFromPixels(px, w, h, ui.PixelFormat.rgba8888, done.add);
    while (done.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    return done.first;
  });
}
