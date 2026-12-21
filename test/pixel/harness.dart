// Pixel comparison against the design references (design/reference/*.png).
//
// The references are the prototype rendered by tool/design/render_refs.js
// with test/pixel/fonts/NotoSansJP.ttf; the app is rendered here with the
// same font at the same size, then compared pixel by pixel.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';

const fontFile = 'test/pixel/fonts/NotoSansJP.ttf';

/// The references are rendered at the phone's density (iPhone: 3x) so 0.5px
/// hairlines and small text are drawn as on the device; the app is pumped at
/// the same devicePixelRatio. Sizes below are logical px unless they say
/// physical. A screen passes only when all three gates pass.
const pixelScale = 3;

// Gate 1: share of differing pixels (limit: the screen's threshold in
// design/coverage.json).
/// A pixel counts as different when any channel differs by more than this
/// from every reference pixel within [shiftTolerance] physical px (Chebyshev
/// distance). Together they absorb anti-aliasing and the sub-pixel glyph
/// placement that differs between Chromium and Flutter, while a misplaced,
/// missing or wrongly coloured element still counts.
const channelTolerance = 24;
const shiftTolerance = 2;

// Gate 2: colour of flat areas. Colour mistakes over large areas (white vs
// cream, a Material tint behind the content) stay under [channelTolerance],
// so flat areas are compared by colour on their own. The screen is cut into
// [tileSize] tiles (the last row and column may be smaller, down to
// [minTile]); a tile is flat when every reference pixel is within
// [flatTolerance] of the tile's mean in every channel (so gradients, whose
// rendering differs a little between Chromium and Flutter, are left out).
// For a flat tile the median app colour must be within [colourTolerance] of
// the reference mean (median: the edge of a neighbouring element 1px into
// the tile does not move it). Honest screens stay at 3 or less; the colour
// mistakes found on 2026-12-21 are 9 to 16.
const tileSize = 16;
const minTile = 4;
const flatTolerance = 1;
const colourTolerance = 4;
const colourTileLimit = 0;

// Gate 3: the largest single difference. A misplaced text block or button is
// a small share of the screen, so the differing pixels are also grouped into
// regions. Here a pixel differs when nothing within [regionShift] matches it,
// in either image (so the place an element is missing from counts as well as
// the place it moved to; a text 2-5% wider or a bar 3px lower does not), and
// that is not an anti-aliased mix of the colours around it (a hairline a
// third of a pixel lower is not a difference either).
// Differing pixels within [regionGap] of each other form one region (the
// characters of a line of text join up). A region's area is its differing
// pixels in logical px². Honest screens stay under 90; the time range in
// Kiroku moved by 55px is 137.
const regionShift = 7;
const regionGap = 6;
const regionLimit = 100;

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

/// Logical size of a screen (the reference image is [pixelScale] times this),
/// which is the size the screen is pumped at.
Size referenceSize(String name) {
  final b = File('design/reference/$name.png').readAsBytesSync();
  // PNG IHDR: width and height, big endian, at bytes 16..23.
  final d = ByteData.sublistView(b);
  return Size(d.getUint32(16) / pixelScale, d.getUint32(20) / pixelScale);
}

/// Boxes (logical px) left out of the comparison for [name]: the prototype's
/// own demo controls, found by tool/design/render_refs.js.
List<Rect> ignoredBoxes(String name) {
  final index = _index ??= {
    for (final e in jsonDecode(
      File('design/reference/index.json').readAsStringSync(),
    ) as List<dynamic>)
      (e as Map<String, dynamic>)['name'] as String: e,
  };
  return [
    for (final b in (index[name]?['ignore'] as List<dynamic>?) ?? const [])
      Rect.fromLTWH(
        (b['x'] as num).toDouble(),
        (b['y'] as num).toDouble(),
        (b['w'] as num).toDouble(),
        (b['h'] as num).toDouble(),
      ),
  ];
}

Map<String, Map<String, dynamic>>? _index;

class PixelRegion {
  const PixelRegion(this.area, this.rect);
  static const none = PixelRegion(0, Rect.zero);

  /// Differing pixels in the region, logical px².
  final double area;

  /// Bounding box, logical px.
  final Rect rect;

  Map<String, Object> toJson() => {
    'area': double.parse(area.toStringAsFixed(1)),
    'x': rect.left.round(),
    'y': rect.top.round(),
    'w': rect.width.round(),
    'h': rect.height.round(),
  };

  @override
  String toString() =>
      '${area.toStringAsFixed(0)} px² at '
      '(${rect.left.round()}, ${rect.top.round()}) '
      '${rect.width.round()}×${rect.height.round()}';
}

class PixelResult {
  PixelResult({
    required this.diffRatio,
    required this.width,
    required this.height,
    required this.flatTiles,
    required this.colourTiles,
    required this.colourMaxDelta,
    required this.largest,
  });

  /// Share of differing pixels (gate 1).
  final double diffRatio;

  /// Logical size.
  final int width, height;

  /// Flat reference tiles checked, and those whose colour differs (gate 2).
  final int flatTiles;
  final List<Rect> colourTiles;

  /// Largest channel difference over all flat tiles.
  final int colourMaxDelta;

  /// Largest connected region of differing pixels (gate 3).
  final PixelRegion largest;

  String get percent => '${(diffRatio * 100).toStringAsFixed(2)}%';

  /// Why the screen fails against [threshold]; empty when it passes.
  List<String> failures(double threshold) => [
    if (diffRatio > threshold)
      '$percent of pixels differ (limit ${(threshold * 100).toStringAsFixed(0)}%)',
    if (colourTiles.length > colourTileLimit)
      '${colourTiles.length} flat ${tileSize}pt tiles have a different colour '
          '(max Δ$colourMaxDelta per channel, limit $colourTolerance), first at '
          '(${colourTiles.first.left.round()}, ${colourTiles.first.top.round()})',
    if (largest.area > regionLimit)
      'one region differs: $largest (limit $regionLimit px²)',
  ];

  Map<String, Object> toJson() => {
    'diff': diffRatio,
    'flatTiles': flatTiles,
    'colourTiles': colourTiles.length,
    'colourMaxDelta': colourMaxDelta,
    'region': largest.toJson(),
  };
}

/// Captures what is on screen, compares it with design/reference/[name].png
/// and writes build/pixel/[name].app.png and [name].diff.png.
///
/// diff.png: the reference faded; red = differing pixel (gate 1); blue tile =
/// flat area of the wrong colour (gate 2); orange box = the largest differing
/// region (gate 3; thick when over the limit); grey hatching = left out
/// (prototype-only controls, design/reference/index.json `ignore`).
Future<PixelResult> compareWithReference(WidgetTester t, String name) async {
  final logical = referenceSize(name);
  const s = pixelScale;
  final w = logical.width.toInt() * s, h = logical.height.toInt() * s;
  final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
  final result = await t.runAsync(() async {
    // The root layer maps logical to physical px, so the bounds are physical.
    final appImage = await layer.toImage(
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
    );
    var app = (await appImage.toByteData(format: ui.ImageByteFormat.rawRgba))!
        .buffer
        .asUint8List();
    final codec = await ui.instantiateImageCodec(
      File('design/reference/$name.png').readAsBytesSync(),
    );
    final refImage = (await codec.getNextFrame()).image;
    expect(refImage.width, w, reason: 'reference $name is not ${s}x');
    final ref = (await refImage.toByteData(format: ui.ImageByteFormat.rawRgba))!
        .buffer
        .asUint8List();
    // The prototype's demo controls are not in the app: left out (the app's
    // pixels there are taken as equal to the reference).
    final ignore = ignoredBoxes(name);
    if (ignore.isNotEmpty) {
      app = Uint8List.fromList(app);
      for (final r in ignore) {
        for (var y = r.top.toInt() * s; y < r.bottom.toInt() * s; y++) {
          if (y < 0 || y >= h) continue;
          for (var x = r.left.toInt() * s; x < r.right.toInt() * s; x++) {
            if (x < 0 || x >= w) continue;
            final o = (y * w + x) * 4;
            app.setRange(o, o + 4, ref, o);
          }
        }
      }
    }

    final bad = _differingPixels(app, ref, w, h);
    final (flat, colourTiles, maxDelta) = _colourTiles(app, ref, w, h);
    // Regions ignore shifts up to [regionShift] (1 logical px and a bit):
    // text that is a little wider or a bar 1px lower is not a misplaced
    // element. Both directions, so the place an element is missing from
    // counts as well as the place it moved to.
    final moved = _differingPixels(
      app,
      ref,
      w,
      h,
      shift: regionShift * pixelScale,
      both: true,
      blend: 2,
    );
    final (largest, box) = _largestRegion(moved, w, h);

    final diff = Uint8List(w * h * 4);
    var badCount = 0;
    for (var i = 0; i < w * h; i++) {
      final o = i * 4;
      if (bad[i] == 1) {
        badCount++;
        diff[o] = 255;
      } else {
        // Faded reference so the marks have context.
        final g = 200 + (ref[o] + ref[o + 1] + ref[o + 2]) ~/ 15;
        diff[o] = diff[o + 1] = diff[o + 2] = g > 255 ? 255 : g;
      }
      diff[o + 3] = 255;
    }
    for (final r in colourTiles) {
      final x0 = r.left.toInt() * s, y0 = r.top.toInt() * s;
      final x1 = r.right.toInt() * s, y1 = r.bottom.toInt() * s;
      for (var y = y0; y < y1; y++) {
        for (var x = x0; x < x1; x++) {
          final o = (y * w + x) * 4;
          final edge = y < y0 + s || y >= y1 - s || x < x0 + s || x >= x1 - s;
          if (edge) {
            diff[o] = 0;
            diff[o + 1] = 90;
            diff[o + 2] = 255;
          } else if (bad[y * w + x] == 0) {
            diff[o] = diff[o] * 2 ~/ 3;
            diff[o + 1] = diff[o + 1] * 2 ~/ 3 + 40;
            diff[o + 2] = 255;
          }
        }
      }
    }
    for (final r in ignore) {
      for (var y = r.top.toInt() * s; y < r.bottom.toInt() * s; y++) {
        for (var x = r.left.toInt() * s; x < r.right.toInt() * s; x++) {
          if (x < 0 || y < 0 || x >= w || y >= h || (x + y) % 12 > 1) continue;
          final o = (y * w + x) * 4;
          diff[o] = diff[o + 1] = diff[o + 2] = 150;
        }
      }
    }
    if (box != null) {
      final (x0, y0, x1, y1) = box;
      final thick = largest.area > regionLimit ? 2 * s : s;
      for (var y = y0 - thick; y <= y1 + thick; y++) {
        for (var x = x0 - thick; x <= x1 + thick; x++) {
          if (x < 0 || y < 0 || x >= w || y >= h) continue;
          if (x >= x0 && x <= x1 && y >= y0 && y <= y1) continue;
          final o = (y * w + x) * 4;
          diff[o] = 255;
          diff[o + 1] = 140;
          diff[o + 2] = 0;
        }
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
    return PixelResult(
      diffRatio: badCount / (w * h),
      width: logical.width.toInt(),
      height: logical.height.toInt(),
      flatTiles: flat,
      colourTiles: colourTiles,
      colourMaxDelta: maxDelta,
      largest: largest,
    );
  });
  return result!;
}

/// 1 where the app pixel differs from every reference pixel within [shift]
/// physical px. With [both], also where the reference pixel differs from every
/// app pixel within [shift] (an element missing from the app counts too).
/// With [blend] > 0 a pixel also matches when every channel lies within the
/// range of the other image's pixels within [blend] physical px: an
/// anti-aliased edge (a mix of two neighbouring colours) of a line that sits
/// a fraction of a pixel off.
Uint8List _differingPixels(
  Uint8List app,
  Uint8List ref,
  int w,
  int h, {
  int shift = shiftTolerance,
  bool both = false,
  int blend = 0,
}) {
  final bad = Uint8List(w * h);
  void pass(Uint8List a, Uint8List b) {
    for (var y = 0; y < h; y++) {
      final ya = y - shift < 0 ? 0 : y - shift;
      final yb = y + shift >= h ? h - 1 : y + shift;
      for (var x = 0; x < w; x++) {
        final i = y * w + x, o = i * 4;
        if (bad[i] == 1) continue;
        final ar = a[o], ag = a[o + 1], ab = a[o + 2];
        // Same position first: most pixels match there.
        if ((ar - b[o]).abs() <= channelTolerance &&
            (ag - b[o + 1]).abs() <= channelTolerance &&
            (ab - b[o + 2]).abs() <= channelTolerance) {
          continue;
        }
        final xa = x - shift < 0 ? 0 : x - shift;
        final xb = x + shift >= w ? w - 1 : x + shift;
        var match = false;
        for (var yy = ya; yy <= yb && !match; yy++) {
          for (var xx = xa; xx <= xb; xx++) {
            final r = (yy * w + xx) * 4;
            if ((ar - b[r]).abs() <= channelTolerance &&
                (ag - b[r + 1]).abs() <= channelTolerance &&
                (ab - b[r + 2]).abs() <= channelTolerance) {
              match = true;
              break;
            }
          }
        }
        if (!match && blend > 0) {
          match = true;
          for (var c = 0; c < 3 && match; c++) {
            var lo = 255, hi = 0;
            for (var yy = y - blend; yy <= y + blend; yy++) {
              if (yy < 0 || yy >= h) continue;
              for (var xx = x - blend; xx <= x + blend; xx++) {
                if (xx < 0 || xx >= w) continue;
                final v = b[(yy * w + xx) * 4 + c];
                if (v < lo) lo = v;
                if (v > hi) hi = v;
              }
            }
            final v = a[o + c];
            match = v >= lo - channelTolerance && v <= hi + channelTolerance;
          }
        }
        if (!match) bad[i] = 1;
      }
    }
  }

  pass(app, ref);
  if (both) pass(ref, app);
  return bad;
}

/// Flat reference tiles whose app colour differs. Returns (flat tiles
/// checked, failing tiles in logical px, largest channel difference).
(int, List<Rect>, int) _colourTiles(
  Uint8List app,
  Uint8List ref,
  int w,
  int h,
) {
  const s = pixelScale, tp = tileSize * s;
  final failing = <Rect>[];
  var flat = 0, maxDelta = 0;
  final hist = List.generate(3, (_) => Int32List(256));
  const minPx = minTile * s;
  for (var y0 = 0; y0 + minPx <= h; y0 += tp) {
    final y1 = y0 + tp < h ? y0 + tp : h;
    tiles:
    for (var x0 = 0; x0 + minPx <= w; x0 += tp) {
      final x1 = x0 + tp < w ? x0 + tp : w;
      final n = (y1 - y0) * (x1 - x0);
      final sum = [0, 0, 0];
      for (var y = y0; y < y1; y++) {
        for (var x = x0; x < x1; x++) {
          final o = (y * w + x) * 4;
          for (var c = 0; c < 3; c++) {
            sum[c] += ref[o + c];
          }
        }
      }
      final mean = [for (final v in sum) v / n];
      for (var y = y0; y < y1; y++) {
        for (var x = x0; x < x1; x++) {
          final o = (y * w + x) * 4;
          for (var c = 0; c < 3; c++) {
            if ((ref[o + c] - mean[c]).abs() > flatTolerance) continue tiles;
          }
        }
      }
      flat++;
      for (final hc in hist) {
        hc.fillRange(0, 256, 0);
      }
      for (var y = y0; y < y1; y++) {
        for (var x = x0; x < x1; x++) {
          final o = (y * w + x) * 4;
          for (var c = 0; c < 3; c++) {
            hist[c][app[o + c]]++;
          }
        }
      }
      var delta = 0;
      for (var c = 0; c < 3; c++) {
        var acc = 0, median = 0;
        while ((acc += hist[c][median]) * 2 < n) {
          median++;
        }
        final d = (median - mean[c]).abs().round();
        if (d > delta) delta = d;
      }
      if (delta > maxDelta) maxDelta = delta;
      if (delta > colourTolerance) {
        failing.add(
          Rect.fromLTRB(
            (x0 ~/ s).toDouble(),
            (y0 ~/ s).toDouble(),
            (x1 ~/ s).toDouble(),
            (y1 ~/ s).toDouble(),
          ),
        );
      }
    }
  }
  return (flat, failing, maxDelta);
}

/// The largest region of differing pixels, where pixels within [regionGap]
/// logical px of each other belong to one region. Also returns its bounding
/// box in physical px.
(PixelRegion, (int, int, int, int)?) _largestRegion(
  Uint8List bad,
  int w,
  int h,
) {
  // Work on a grid of logical pixels: a cell's weight is its differing
  // physical pixels.
  const s = pixelScale;
  final cw = w ~/ s, ch = h ~/ s;
  final weight = Int32List(cw * ch);
  for (var y = 0; y < ch * s; y++) {
    for (var x = 0; x < cw * s; x++) {
      if (bad[y * w + x] == 1) weight[(y ~/ s) * cw + x ~/ s]++;
    }
  }
  final label = Int32List(cw * ch);
  final queue = Int32List(cw * ch);
  var best = 0, bestBox = (0, 0, 0, 0), next = 0;
  for (var start = 0; start < cw * ch; start++) {
    if (weight[start] == 0 || label[start] != 0) continue;
    next++;
    var head = 0, tail = 0, total = 0;
    var x0 = cw, y0 = ch, x1 = -1, y1 = -1;
    queue[tail++] = start;
    label[start] = next;
    while (head < tail) {
      final i = queue[head++];
      final cx = i % cw, cy = i ~/ cw;
      total += weight[i];
      if (cx < x0) x0 = cx;
      if (cx > x1) x1 = cx;
      if (cy < y0) y0 = cy;
      if (cy > y1) y1 = cy;
      for (var ny = cy - regionGap; ny <= cy + regionGap; ny++) {
        if (ny < 0 || ny >= ch) continue;
        for (var nx = cx - regionGap; nx <= cx + regionGap; nx++) {
          if (nx < 0 || nx >= cw) continue;
          final j = ny * cw + nx;
          if (weight[j] == 0 || label[j] != 0) continue;
          label[j] = next;
          queue[tail++] = j;
        }
      }
    }
    if (total > best) {
      best = total;
      bestBox = (x0, y0, x1, y1);
    }
  }
  if (best == 0) return (PixelRegion.none, null);
  final (x0, y0, x1, y1) = bestBox;
  return (
    PixelRegion(
      best / (s * s),
      Rect.fromLTRB(
        x0.toDouble(),
        y0.toDouble(),
        (x1 + 1).toDouble(),
        (y1 + 1).toDouble(),
      ),
    ),
    (x0 * s, y0 * s, (x1 + 1) * s - 1, (y1 + 1) * s - 1),
  );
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
