// 앱 아이콘·스플래시 이미지를 게임 안의 그림(painters.dart)으로 그려 PNG 로 저장한다.
//   flutter test tool/render_icon_test.dart
//   dart run flutter_launcher_icons && dart run flutter_native_splash:create
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:raise_pick/data/balance.dart';
import 'package:raise_pick/ui/painters.dart';

const _size = 1024.0;
const _pickTier = 6; // 다이아

Future<void> _save(String path, void Function(Canvas c) draw) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec, const Rect.fromLTWH(0, 0, _size, _size));
  draw(canvas);
  final img = await rec.endRecording().toImage(_size.toInt(), _size.toInt());
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
}

void _background(Canvas c) {
  const rect = Rect.fromLTWH(0, 0, _size, _size);
  c.drawRect(
    rect,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.2),
        radius: 0.85,
        colors: [Color(0xFFF2A541), Color(0xFF8A3F12), Color(0xFF2A1408)],
        stops: [0, 0.55, 1],
      ).createShader(rect),
  );
}

/// 바위 + 곡괭이. [scale] 은 그림이 차지하는 비율 (적응형 아이콘은 안전 영역 때문에 작게).
void _art(Canvas c, double scale, {bool rock = true}) {
  final s = _size * scale;
  final o = (_size - s) / 2;
  c.save();
  c.translate(o, o);
  if (rock) {
    c.save();
    c.translate(s * 0.06, s * 0.34);
    RockPainter(
      biome: Balance.biomes[0],
      seed: 7,
      damageRatio: 0.35,
      boss: false,
      flash: 0,
      golden: true,
      time: 0.4,
    ).paint(c, Size(s * 0.66, s * 0.66));
    c.restore();
  }
  c.save();
  c.translate(s * 0.08, s * 0.04);
  PickaxePainter(_pickTier).paint(c, Size(s * 0.86, s * 0.86));
  c.restore();
  c.restore();
}

void main() {
  test('render icons', () async {
    Directory('assets/icon').createSync(recursive: true);
    await _save('assets/icon/icon.png', (c) {
      _background(c);
      _art(c, 0.92);
    });
    await _save('assets/icon/background.png', _background);
    await _save('assets/icon/foreground.png', (c) => _art(c, 0.62));
    await _save('assets/icon/splash.png', (c) => _art(c, 0.9, rock: false));
  });
}
