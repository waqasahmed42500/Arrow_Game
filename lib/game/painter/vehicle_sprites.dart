import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/arrow.dart';

/// The vehicle pictures: car (1 cell), minibus (2) and bus (3), each seen
/// side-on (facing right), driving up and driving down. They are white, and
/// the game tints them with the bus colour.
class VehicleSprites {
  static final Map<String, (ui.Image, ui.Rect)> _images = {};

  /// The lock, key and chain, each with the part of the picture in use.
  static final Map<String, (ui.Image, ui.Rect)> extras = {};

  /// Call once before the game starts. A missing picture is skipped and that
  /// vehicle is drawn by code instead.
  static Future<void> load() async {
    // Passengers are used whole, so both poses keep their feet in one place.
    for (final colour in const [
      'red', 'blue', 'green', 'yellow', 'purple', 'pink', 'teal', 'orange'
    ]) {
      for (final pose in const ['idle', 'cheer']) {
        final name = 'passenger_${colour}_$pose';
        try {
          final data = await rootBundle.load('assets/images/$name.png');
          final codec =
              await ui.instantiateImageCodec(data.buffer.asUint8List());
          final image = (await codec.getNextFrame()).image;
          codec.dispose();
          extras[name] = (
            image,
            ui.Rect.fromLTWH(
                0, 0, image.width.toDouble(), image.height.toDouble())
          );
        } catch (error) {
          debugPrint('Picture $name not loaded: $error');
        }
      }
    }
    for (final name in const ['lock', 'bus_key', 'bus_chain', 'ring_platform_half']) {
      try {
        final data = await rootBundle.load('assets/images/$name.png');
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List(),
            targetWidth: name == 'ring_platform_half' ? 1152 : 512);
        final image = (await codec.getNextFrame()).image;
        codec.dispose();
        extras[name] = (image, await _visiblePart(image));
      } catch (error) {
        debugPrint('Picture $name not loaded: $error');
      }
    }
    for (final kind in const ['car', 'mini', 'bus']) {
      for (final view in const ['side', 'up', 'down']) {
        final name = '${kind}_$view';
        try {
          final data = await rootBundle.load('assets/images/$name.png');
          final codec =
              await ui.instantiateImageCodec(data.buffer.asUint8List());
          final image = (await codec.getNextFrame()).image;
          codec.dispose();
          _images[name] = (image, await _visiblePart(image));
        } catch (error) {
          debugPrint('Vehicle picture $name not loaded: $error');
        }
      }
    }
  }

  /// The pictures have wide empty borders; this finds the vehicle inside.
  static Future<ui.Rect> _visiblePart(ui.Image image) async {
    final bytes = (await image.toByteData())!;
    var left = image.width, top = image.height, right = 0, bottom = 0;
    for (var y = 0; y < image.height; y += 2) {
      for (var x = 0; x < image.width; x += 2) {
        if (bytes.getUint8((y * image.width + x) * 4 + 3) < 40) continue;
        left = min(left, x);
        right = max(right, x + 2);
        top = min(top, y);
        bottom = max(bottom, y + 2);
      }
    }
    return ui.Rect.fromLTRB(
        left.toDouble(), top.toDouble(), right.toDouble(), bottom.toDouble());
  }

  /// Where the middle of the roof is in each picture, as a share of the
  /// vehicle's width and height. The arrow goes there.
  static const _roofs = {
    'car_side': ui.Offset(.39, .17),
    'car_up': ui.Offset(.5, .29),
    'car_down': ui.Offset(.5, .18),
    'mini_side': ui.Offset(.38, .17),
    'mini_up': ui.Offset(.5, .35),
    'mini_down': ui.Offset(.5, .29),
    'bus_side': ui.Offset(.42, .18),
    'bus_up': ui.Offset(.5, .33),
    'bus_down': ui.Offset(.5, .29),
  };

  /// Draws the vehicle centred on (0, 0), measured in cells. Returns the
  /// middle of its roof, or null when there is no picture for it.
  static ui.Offset? paint(ui.Canvas canvas, Arrow a, ui.Color colour) {
    final horizontal = a.direction.dc != 0;
    final kind = a.length == 1 ? 'car' : (a.length == 2 ? 'mini' : 'bus');
    final view = horizontal
        ? 'side'
        : (a.direction == Direction.up ? 'up' : 'down');
    final sprite = _images['${kind}_$view'];
    if (sprite == null) return null;
    final (image, source) = sprite;

    final box = horizontal
        // A side-on car is lower, so it doesn't look stretched upwards.
        ? ui.Size(a.length - .06, a.length == 1 ? .72 : .78)
        // Upright vehicles are narrower, so they don't look fat.
        : ui.Size(a.length == 1 ? .7 : .76, a.length - .06);
    // "Along" is the driving axis, "across" the other one.
    final along = horizontal ? box.width : box.height;
    var across = horizontal ? box.height : box.width;
    final srcAlong = horizontal ? source.width : source.height;
    final srcAcross = horizontal ? source.height : source.width;
    var scale = across / srcAcross;
    // Never squash a picture much: make it a little narrower instead.
    if (srcAlong * scale > along * 1.2) {
      scale = along * 1.2 / srcAlong;
      across = srcAcross * scale;
    }

    // Keep both ends in shape and stretch only the middle to fill the cells.
    final stretch = srcAlong * scale < along;
    final head = stretch ? (kind == 'bus' && horizontal ? .42 : .34) : 0.0;
    final tail = stretch ? (kind == 'bus' && horizontal ? .28 : .34) : 0.0;
    final from = [0.0, head, 1 - tail, 1.0];
    final to = stretch
        ? [0.0, head * srcAlong * scale, along - tail * srcAlong * scale, along]
        : [0.0, 0.0, along, along];

    // Tint the white picture and lift it a little: the body is light grey,
    // so a plain tint would look dull. Black tyres stay black.
    const lift = 1.16;
    final tint =
        ui.Color.lerp(colour, const ui.Color(0xFFFFFFFF), .08)!;
    final paint = ui.Paint()
      ..filterQuality = ui.FilterQuality.medium
      ..colorFilter = ui.ColorFilter.matrix(<double>[
        tint.r * lift, 0, 0, 0, 0, //
        0, tint.g * lift, 0, 0, 0, //
        0, 0, tint.b * lift, 0, 0, //
        0, 0, 0, 1, 0,
      ]);

    canvas.save();
    if (a.direction == Direction.left) canvas.scale(-1, 1);
    canvas.drawOval(
        ui.Rect.fromCenter(
            center: ui.Offset(.04, horizontal ? box.height * .36 : .08),
            width: box.width * .96,
            height: horizontal ? .24 : box.height * .9),
        ui.Paint()
          ..color = const ui.Color(0x40000000)
          ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, .05));
    for (var i = 0; i < 3; i++) {
      if (from[i + 1] <= from[i] || to[i + 1] <= to[i]) continue;
      final a0 = from[i] * srcAlong, a1 = from[i + 1] * srcAlong;
      canvas.drawImageRect(
          image,
          horizontal
              ? ui.Rect.fromLTRB(source.left + a0, source.top,
                  source.left + a1, source.bottom)
              : ui.Rect.fromLTRB(source.left, source.top + a0, source.right,
                  source.top + a1),
          horizontal
              ? ui.Rect.fromLTRB(to[i] - along / 2, -across / 2,
                  to[i + 1] - along / 2 + .004, across / 2)
              : ui.Rect.fromLTRB(-across / 2, to[i] - along / 2, across / 2,
                  to[i + 1] - along / 2 + .004),
          paint);
    }
    canvas.restore();
    final roof = _roofs['${kind}_$view']!;
    final x = (roof.dx - .5) * (horizontal ? along : across);
    final y = (roof.dy - .5) * (horizontal ? across : along);
    return ui.Offset(a.direction == Direction.left ? -x : x, y);
  }
}