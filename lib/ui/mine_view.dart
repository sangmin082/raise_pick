import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../core/big_number.dart';
import '../data/balance.dart';
import '../game/game_controller.dart';
import 'painters.dart';

/// 상단 채굴 화면. 자체 Ticker 로 게임 시간을 흘리고 이펙트를 그린다.
class MineView extends StatefulWidget {
  final GameController game;
  const MineView({super.key, required this.game});

  @override
  State<MineView> createState() => _MineViewState();
}

class _MineViewState extends State<MineView>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  final _rng = math.Random();

  final List<FloatingText> _texts = [];
  final List<Particle> _particles = [];
  final _effectsRepaint = ValueNotifier<int>(0);

  double _swing = 0; // 곡괭이 휘두르기 0..1
  double _flash = 0;
  double _shake = 0;
  Offset _rockCenter = Offset.zero;
  double _rockSize = 200;

  StreamSubscription<GameEvent>? _sub;

  GameController get game => widget.game;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
    _sub = game.events.listen(_onEvent);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _sub?.cancel();
    _effectsRepaint.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    var dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (dt <= 0) return;
    dt = math.min(dt, 0.25); // 탭 전환 등으로 멈췄다 돌아온 경우 보호
    game.tick(dt);

    _swing = math.max(0, _swing - dt * 7);
    _flash = math.max(0, _flash - dt * 8);
    _shake = math.max(0, _shake - dt * 30);

    for (final t in _texts) {
      t.age += dt;
      t.position += Offset(0, -60 * dt);
    }
    _texts.removeWhere((t) => t.age >= t.life);
    for (final p in _particles) {
      p.age += dt;
      p.velocity += Offset(0, 900 * dt);
      p.position += p.velocity * dt;
    }
    _particles.removeWhere((p) => p.age >= p.life);
    _effectsRepaint.value++;
    setState(() {});
  }

  void _onEvent(GameEvent e) {
    if (!mounted) return;
    if (e is RockBrokenEvent) {
      final biome = Balance.biomeFor(game.state.floor);
      _burst(_rockCenter, e.wasBoss ? 40 : 18, [
        biome.rockLight,
        biome.rockDark,
        Colors.amber,
      ]);
      _texts.add(FloatingText(
        '+${e.gold.format()}',
        _rockCenter + Offset(0, -_rockSize * 0.35),
        Colors.amberAccent,
        e.wasBoss ? 30 : 22,
        life: 1.2,
      ));
    }
  }

  void _burst(Offset at, int count, List<Color> colors) {
    for (var i = 0; i < count; i++) {
      final a = _rng.nextDouble() * 2 * math.pi;
      final speed = 150 + _rng.nextDouble() * 350;
      _particles.add(Particle(
        at + Offset((_rng.nextDouble() - 0.5) * 40, (_rng.nextDouble() - 0.5) * 40),
        Offset(math.cos(a) * speed, math.sin(a) * speed - 250),
        colors[_rng.nextInt(colors.length)],
        4 + _rng.nextDouble() * 7,
        0.6 + _rng.nextDouble() * 0.5,
      ));
    }
    // 화면에 너무 많이 쌓이지 않도록
    if (_particles.length > 300) _particles.removeRange(0, _particles.length - 300);
  }

  void _onPointerDown(PointerDownEvent e) {
    // 상단 층 정보 바(버튼)를 누른 경우는 채굴로 치지 않는다.
    if (e.localPosition.dy < 96) return;
    final result = game.tap();
    _swing = 1;
    _flash = 1;
    _shake = result.crit ? 10 : 4;
    final pos = e.localPosition + Offset((_rng.nextDouble() - 0.5) * 30, -20);
    _texts.add(FloatingText(
      result.crit ? '치명타! ${result.damage.format()}' : result.damage.format(),
      pos,
      result.crit ? Colors.orangeAccent : Colors.white,
      result.crit ? 28 : 20,
    ));
    if (_texts.length > 40) _texts.removeAt(0);
    final biome = Balance.biomeFor(game.state.floor);
    _burst(
      _rockCenter + Offset(_rockSize * 0.25, -_rockSize * 0.1),
      result.crit ? 8 : 4,
      [biome.rockLight, biome.rockDark],
    );
    if (game.state.haptics) {
      result.crit ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = game.state;
    final biome = Balance.biomeFor(s.floor);
    final maxHp = game.rockMaxHp;
    final hpRatio = maxHp.isZero
        ? 0.0
        : (s.rockHp / maxHp).toDouble().clamp(0.0, 1.0);
    final boss = game.onBossFloor;

    return LayoutBuilder(builder: (context, c) {
      _rockSize = math.min(c.maxWidth * 0.62, c.maxHeight * 0.55) *
          (boss ? 1.12 : 1.0);
      _rockCenter = Offset(c.maxWidth / 2, c.maxHeight * 0.55);
      final shakeOffset = _shake > 0
          ? Offset((_rng.nextDouble() - 0.5) * _shake,
              (_rng.nextDouble() - 0.5) * _shake)
          : Offset.zero;
      final pickSize = _rockSize * 0.75;

      return Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _onPointerDown,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                    painter: CaveBackgroundPainter(
                        biome, (s.floor - 1) ~/ Balance.floorsPerBiome)),
              ),
            ),
            // 바위
            Positioned(
              left: _rockCenter.dx - _rockSize / 2 + shakeOffset.dx,
              top: _rockCenter.dy - _rockSize / 2 + shakeOffset.dy,
              width: _rockSize,
              height: _rockSize,
              child: CustomPaint(
                painter: RockPainter(
                  biome: biome,
                  seed: s.floor * 31 + s.rocksBrokenOnFloor,
                  damageRatio: 1 - hpRatio,
                  boss: boss,
                  flash: _flash,
                ),
              ),
            ),
            // 곡괭이: 손잡이 끝을 축으로 회전
            Positioned(
              left: _rockCenter.dx + _rockSize * 0.02,
              top: _rockCenter.dy - _rockSize * 0.58,
              width: pickSize,
              height: pickSize,
              child: Transform.rotate(
                // 평소엔 뒤로 젖힌 자세, 탭하면 바위 쪽(반시계)으로 내려친다
                angle: 0.35 - _swingCurve(_swing) * 1.0,
                origin: Offset(pickSize * (0.85 - 0.5), pickSize * (0.92 - 0.5)),
                child: Transform.flip(
                  flipX: true,
                  child: CustomPaint(painter: PickaxePainter(s.pickTier)),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: EffectsPainter(_texts, _particles, _effectsRepaint),
                ),
              ),
            ),
            // 상단 정보
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: _FloorBar(game: game),
            ),
            // HP 바
            Positioned(
              left: c.maxWidth * 0.14,
              right: c.maxWidth * 0.14,
              top: _rockCenter.dy + _rockSize * 0.48,
              child: _HpBar(ratio: hpRatio, hp: s.rockHp, max: maxHp, boss: boss),
            ),
          ],
        ),
      );
    });
  }

  /// 휘두를 때 빠르게 내려치고 천천히 돌아오는 곡선.
  double _swingCurve(double t) => t <= 0 ? 0 : math.sin(t * math.pi / 2);
}

class _FloorBar extends StatelessWidget {
  final GameController game;
  const _FloorBar({required this.game});

  @override
  Widget build(BuildContext context) {
    final s = game.state;
    final biome = Balance.biomeFor(s.floor);
    final boss = game.onBossFloor;
    final timeLeft = game.bossTimeLeft;
    final cleared = s.floor < s.maxFloor;
    const textStyle = TextStyle(
        color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18);

    return Container(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
      color: Colors.black.withValues(alpha: 0.25),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: game.canGoDown ? game.goDown : null,
                icon: const Icon(Icons.chevron_left),
                color: Colors.white,
                disabledColor: Colors.white24,
                tooltip: '위층',
              ),
              Expanded(
                child: Column(
                  children: [
                    Text('지하 ${s.floor}층${boss ? '  보스' : ''}',
                        style: textStyle),
                    Text(biome.name,
                        style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
              IconButton(
                onPressed: game.canGoUp ? game.goUp : null,
                icon: const Icon(Icons.chevron_right),
                color: Colors.white,
                disabledColor: Colors.white24,
                tooltip: '아래층',
              ),
            ],
          ),
          Row(
            children: [
              const SizedBox(width: 12),
              Expanded(
                child: timeLeft != null
                    ? _TimerBar(
                        ratio: (timeLeft / game.bossTimeLimit).clamp(0.0, 1.0),
                        label: '보스 제한 시간 ${timeLeft.clamp(0, 999).toStringAsFixed(1)}초')
                    : Text(
                        cleared
                            ? '클리어한 층 (골드 모으는 중)'
                            : '바위 ${s.rocksBrokenOnFloor} / ${game.rocksNeeded}',
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                      ),
              ),
              GestureDetector(
                onTap: () => game.setAutoAdvance(!s.autoAdvance),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: s.autoAdvance
                        ? Colors.green.withValues(alpha: 0.7)
                        : Colors.white12,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    s.autoAdvance ? '자동 진행 ON' : '자동 진행 OFF',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimerBar extends StatelessWidget {
  final double ratio;
  final String label;
  const _TimerBar({required this.ratio, required this.label});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 16,
            backgroundColor: Colors.black45,
            color: ratio > 0.3 ? Colors.orange : Colors.red,
          ),
        ),
        Text(label,
            style: const TextStyle(
                color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

class _HpBar extends StatelessWidget {
  final double ratio;
  final BigNumber hp;
  final BigNumber max;
  final bool boss;
  const _HpBar(
      {required this.ratio, required this.hp, required this.max, required this.boss});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          height: 20,
          decoration: BoxDecoration(
            color: Colors.black54,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.black, width: 2),
          ),
        ),
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: ratio,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: boss
                        ? [Colors.red.shade900, Colors.redAccent]
                        : [Colors.green.shade800, Colors.lightGreenAccent]),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ),
        ),
        Text('${hp.format()} / ${max.format()}',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                shadows: [Shadow(color: Colors.black, blurRadius: 3)])),
      ],
    );
  }
}
