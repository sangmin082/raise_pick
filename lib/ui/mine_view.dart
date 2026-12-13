import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'art_icons.dart';

import '../core/big_number.dart';
import '../data/balance.dart';
import '../data/content.dart';
import '../game/game_controller.dart';
import '../services/sound.dart';
import 'painters.dart';
import 'widgets.dart';

/// 상단 채굴 화면. 자체 Ticker 로 게임 시간을 흘리고 이펙트를 그린다.
class MineView extends StatefulWidget {
  final GameController game;
  final SoundService sound;
  final ValueChanged<ChestReward> onChestOpened;
  const MineView({
    super.key,
    required this.game,
    required this.sound,
    required this.onChestOpened,
  });

  @override
  State<MineView> createState() => _MineViewState();
}

class _MineViewState extends State<MineView>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _time = 0;
  final _rng = math.Random();

  final List<FloatingText> _texts = [];
  final List<Particle> _particles = [];
  final List<Impact> _impacts = [];
  double _emberAcc = 0;
  final _effectsRepaint = ValueNotifier<int>(0);

  double _swing = 0; // 곡괭이 휘두르기 0..1
  double _flash = 0;
  double _shake = 0;
  Offset _rockCenter = Offset.zero;
  double _rockSize = 200;
  Rect _chestRect = Rect.zero;
  Rect _skillZone = Rect.zero;
  Size _viewSize = Size.zero;
  bool _musicStarted = false;

  static const double _barHeight = 96;

  StreamSubscription<GameEvent>? _sub;

  GameController get game => widget.game;
  SoundService get sound => widget.sound;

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
    _time += dt;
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
      p.velocity += Offset(0, 900 * p.gravity * dt);
      if (p.kind == ParticleKind.ember) {
        p.velocity = Offset(math.sin(p.age * 6 + p.spin) * 30, p.velocity.dy);
      }
      p.position += p.velocity * dt;
      p.rotation += p.spin * dt;
    }
    _particles.removeWhere((p) => p.age >= p.life);
    for (final im in _impacts) {
      im.age += dt;
    }
    _impacts.removeWhere((im) => im.age >= im.life);
    // 피버 중엔 화면 아래에서 불씨가 피어오른다
    if (game.feverActive && _viewSize != Size.zero) {
      _emberAcc += dt * 36;
      while (_emberAcc >= 1) {
        _emberAcc -= 1;
        _particles.add(Particle(
          Offset(_rng.nextDouble() * _viewSize.width, _viewSize.height + 6),
          Offset(0, -(90 + _rng.nextDouble() * 140)),
          _rng.nextBool() ? const Color(0xFFFF7A2E) : Pal.lamp,
          1.6 + _rng.nextDouble() * 2.4,
          1.4 + _rng.nextDouble() * 1.2,
          kind: ParticleKind.ember,
          gravity: 0,
          spin: _rng.nextDouble() * 6,
        ));
      }
    }
    _effectsRepaint.value++;
    setState(() {});
  }

  void _addText(FloatingText t) {
    if (t.coin) {
      // 바위가 연달아 깨질 때 골드 숫자가 겹겹이 쌓이지 않도록 최근 것 하나만 남긴다
      _texts.removeWhere((o) => o.coin && o.age < 0.6);
      t.position += Offset((_rng.nextDouble() - 0.5) * 40, 0);
    }
    _texts.add(t);
    if (_texts.length > 40) _texts.removeAt(0);
  }

  void _onEvent(GameEvent e) {
    if (!mounted) return;
    final biome = Balance.biomeFor(game.state.floor);
    switch (e) {
      case RockBrokenEvent(:final gold, :final wasBoss, :final wasGolden):
        _burst(_rockCenter, wasBoss || wasGolden ? 26 : 14,
            wasGolden
                ? const [Color(0xFFFFD36B), Color(0xFFE8A93A), Color(0xFFFFF1C2)]
                : [biome.rockLight, biome.rockDark, biome.rockLight]);
        _sparkles(_rockCenter, wasBoss || wasGolden ? 16 : 6);
        _impacts.add(Impact(_rockCenter, _rockSize * 0.32, crit: true, life: 0.22));
        _addText(FloatingText(
          '+${gold.format()}',
          _rockCenter + Offset(0, -_rockSize * 0.35),
          _goldText,
          wasBoss || wasGolden ? 30 : 23,
          life: 1.2,
          coin: true,
        ));
        sound.play(Sfx.breakRock, volume: 0.7);
        sound.play(wasGolden ? Sfx.sparkle : Sfx.coin, volume: 0.5);
      case RockSpawnedEvent(:final golden, :final boss):
        if (golden) {
          sound.play(Sfx.sparkle, volume: 0.6);
          _sparkles(_rockCenter, 10);
          _addText(FloatingText('황금 바위!', _rockCenter - Offset(0, _rockSize * 0.55),
              _goldText, 26,
              life: 1.4, tilt: -0.06));
        }
        if (boss && game.bossTimeLeft != null) sound.play(Sfx.boss, volume: 0.7);
      case AutoStrikeEvent(:final damage, :final crit):
        _swing = 1;
        _flash = 0.6;
        _addText(FloatingText(
          damage.format(),
          _rockCenter +
              Offset((_rng.nextDouble() - 0.5) * _rockSize * 0.6,
                  (_rng.nextDouble() - 0.5) * _rockSize * 0.4),
          crit ? _critText : const Color(0xFFBFE6F2),
          crit ? 20 : 15,
          life: 0.6,
        ));
        sound.play(Sfx.tap, volume: 0.35);
      case FeverEvent(:final started):
        if (started) {
          sound.play(Sfx.fever, volume: 0.8);
          _shake = 12;
          _addText(FloatingText('FEVER!',
              _rockCenter - Offset(0, _rockSize * 0.62), const Color(0xFFFF8A3D), 40,
              life: 1.5,
              tilt: -0.08,
              caption: '공격력 x${feverDamageMultiplier.toStringAsFixed(0)}'));
        }
      case SkillUsedEvent(:final skill):
        sound.play(Sfx.skill, volume: 0.8);
        _addText(FloatingText(skill.name, _rockCenter - Offset(0, _rockSize * 0.6),
            Color.lerp(skill.color, Colors.white, 0.25)!, 30,
            life: 1.4, tilt: -0.05));
      default:
        break;
    }
  }

  static const _goldText = Color(0xFFFFD36B);
  static const _critText = Color(0xFFFF8A3D);

  /// 돌 파편: 외곽선 있는 조각이 빙글빙글 튀었다 떨어진다.
  void _burst(Offset at, int count, List<Color> colors) {
    for (var i = 0; i < count; i++) {
      final a = _rng.nextDouble() * 2 * math.pi;
      final speed = 160 + _rng.nextDouble() * 320;
      _particles.add(Particle(
        at + Offset((_rng.nextDouble() - 0.5) * 40, (_rng.nextDouble() - 0.5) * 40),
        Offset(math.cos(a) * speed, math.sin(a) * speed - 260),
        colors[_rng.nextInt(colors.length)],
        7 + _rng.nextDouble() * 9,
        0.6 + _rng.nextDouble() * 0.5,
        rotation: _rng.nextDouble() * math.pi * 2,
        spin: (_rng.nextDouble() - 0.5) * 18,
      ));
    }
    // 화면에 너무 많이 쌓이지 않도록
    if (_particles.length > 300) _particles.removeRange(0, _particles.length - 300);
  }

  /// 반짝이: 네 갈래 별이 천천히 흩어진다.
  void _sparkles(Offset at, int count) {
    for (var i = 0; i < count; i++) {
      final a = _rng.nextDouble() * 2 * math.pi;
      final speed = 60 + _rng.nextDouble() * 160;
      _particles.add(Particle(
        at + Offset((_rng.nextDouble() - 0.5) * _rockSize * 0.5,
            (_rng.nextDouble() - 0.5) * _rockSize * 0.4),
        Offset(math.cos(a) * speed, math.sin(a) * speed - 80),
        _rng.nextBool() ? const Color(0xFFFFE27A) : Colors.white,
        5 + _rng.nextDouble() * 6,
        0.7 + _rng.nextDouble() * 0.5,
        kind: ParticleKind.sparkle,
        gravity: 0.15,
        rotation: _rng.nextDouble(),
        spin: (_rng.nextDouble() - 0.5) * 4,
      ));
    }
  }

  void _onPointerDown(PointerDownEvent e) {
    final p = e.localPosition;
    // 상단 층 정보 바(버튼)와 스킬 버튼을 누른 경우는 채굴로 치지 않는다.
    if (p.dy < _barHeight || _skillZone.contains(p)) return;
    if (!_musicStarted) {
      _musicStarted = true;
      sound.startMusic();
    }
    if (game.chestVisible && _chestRect.inflate(12).contains(p)) {
      final reward = game.openChest();
      if (reward != null) {
        sound.play(Sfx.sparkle);
        _burst(_chestRect.center, 12,
            const [Color(0xFF9A5E2C), Color(0xFFB0703A), Color(0xFF55545C)]);
        _sparkles(_chestRect.center, 18);
        _impacts.add(Impact(_chestRect.center, 46, crit: true, life: 0.25));
        _addText(FloatingText(reward.label, _chestRect.center, _goldText, 24,
            life: 1.6, tilt: -0.05));
        widget.onChestOpened(reward);
      }
      return;
    }
    final result = game.tap();
    _swing = 1;
    _flash = 1;
    _shake = result.crit ? 10 : 4;
    final pos = p + Offset((_rng.nextDouble() - 0.5) * 30, -26);
    _impacts.add(Impact(p, result.crit ? 34 : 20,
        crit: result.crit, angle: _rng.nextDouble()));
    _addText(FloatingText(
      result.damage.format(),
      pos,
      result.crit ? _critText : Pal.text,
      result.crit ? 30 : 20,
      tilt: result.crit ? (_rng.nextDouble() - 0.5) * 0.3 : 0,
      caption: result.crit ? '치명타!' : null,
    ));
    final biome = Balance.biomeFor(game.state.floor);
    _burst(
      _rockCenter + Offset(_rockSize * 0.25, -_rockSize * 0.1),
      result.crit ? 6 : 3,
      [biome.rockLight, biome.rockDark],
    );
    sound.play(result.crit ? Sfx.crit : Sfx.tap, volume: result.crit ? 0.8 : 0.5);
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
    final fever = game.feverActive;

    return LayoutBuilder(builder: (context, c) {
      _rockSize = math.min(c.maxWidth * 0.58, c.maxHeight * 0.52) *
          (boss ? 1.12 : 1.0);
      _viewSize = Size(c.maxWidth, c.maxHeight);
      _rockCenter = Offset(c.maxWidth / 2, c.maxHeight * 0.56);
      final shakeOffset = _shake > 0
          ? Offset((_rng.nextDouble() - 0.5) * _shake,
              (_rng.nextDouble() - 0.5) * _shake)
          : Offset.zero;
      final pickSize = _rockSize * 0.75;
      // 화면이 낮은 폰에서도 스킬 버튼 3개가 다 들어가도록 크기를 줄인다
      final skillSize = ((c.maxHeight - _barHeight - 16) / skills.length - 24)
          .clamp(34.0, 50.0);
      _skillZone = Rect.fromLTWH(
          c.maxWidth - skillSize - 14, _barHeight + 8, skillSize + 14, skills.length * (skillSize + 22));

      // 보물 상자: 화면을 가로질러 둥실둥실 이동
      const chestSize = 56.0;
      if (game.chestVisible) {
        final progress = 1 - game.chestTimeLeft / chestVisibleSeconds;
        final x = -chestSize + (c.maxWidth + chestSize) * progress;
        final y = _barHeight + 30 + math.sin(_time * 3) * 12;
        _chestRect = Rect.fromLTWH(x, y, chestSize, chestSize);
      }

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
            if (fever)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          Colors.transparent,
                          const Color(0xFFE0571C).withValues(
                              alpha: 0.28 + 0.1 * math.sin(_time * 10)),
                          const Color(0xFF7A1E08).withValues(alpha: 0.55),
                        ],
                        stops: const [0.5, 0.88, 1],
                      ),
                    ),
                  ),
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
                  golden: s.rockGolden,
                  time: _time,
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
                  child: CustomPaint(
                      painter: PickaxePainter(s.pickTier,
                          skin: skinById(s.skin).colors)),
                ),
              ),
            ),
            if (game.chestVisible)
              Positioned.fromRect(
                rect: _chestRect,
                child: CustomPaint(painter: ChestPainter(_time)),
              ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: EffectsPainter(_texts, _particles, _impacts, _effectsRepaint),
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
            // 피버 게이지 (왼쪽)
            Positioned(
              left: 12,
              top: _barHeight + 14,
              child: _FeverGauge(
                  value: game.feverGauge, active: fever, time: _time,
                  height: math.min(_rockSize * 0.9, c.maxHeight - _barHeight - 60)),
            ),
            // HP 바
            Positioned(
              left: c.maxWidth * 0.16,
              right: c.maxWidth * 0.16,
              top: _rockCenter.dy + _rockSize * 0.48,
              child: _HpBar(ratio: hpRatio, hp: s.rockHp, max: maxHp, boss: boss),
            ),
            // 스킬 버튼 (오른쪽)
            Positioned(
              right: 10,
              top: _barHeight + 10,
              child: Column(
                children: [
                  for (final sk in skills)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _SkillButton(game: game, skill: sk, size: skillSize),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  /// 휘두를 때 빠르게 내려치고 천천히 돌아오는 곡선.
  double _swingCurve(double t) => t <= 0 ? 0 : math.sin(t * math.pi / 2);
}

class _FeverGauge extends StatelessWidget {
  final double value;
  final bool active;
  final double time;
  final double height;
  const _FeverGauge(
      {required this.value, required this.active, required this.time, required this.height});

  @override
  Widget build(BuildContext context) {
    final flicker = (math.sin(time * 12) + 1) / 2;
    return Column(
      children: [
        Transform.scale(
          scale: active ? 1 + flicker * 0.15 : 1,
          child: ArtIcon('flame', size: 22, dim: !active && value < 0.5),
        ),
        const SizedBox(height: 3),
        Container(
          width: 16,
          height: math.max(40, height),
          decoration: BoxDecoration(
            color: Pal.edge.withValues(alpha: 0.85),
            border: Border.all(color: Pal.edge, width: 2),
            borderRadius: BorderRadius.circular(2),
          ),
          alignment: Alignment.bottomCenter,
          child: FractionallySizedBox(
            heightFactor: value.clamp(0.0, 1.0),
            widthFactor: 1,
            child: Container(
              decoration: BoxDecoration(
                color: active
                    ? Color.lerp(const Color(0xFFE0571C), Pal.lamp, flicker)
                    : const Color(0xFFE0571C),
                border: const Border(
                    top: BorderSide(color: Color(0xFFFFD27A), width: 3)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 3),
        OutlineText(active ? 'FEVER' : '피버',
            size: 11, color: active ? Pal.lamp : Pal.textDim, strokeWidth: 2.5),
      ],
    );
  }
}

class _SkillButton extends StatelessWidget {
  final GameController game;
  final SkillDef skill;
  final double size;
  const _SkillButton({required this.game, required this.skill, required this.size});

  @override
  Widget build(BuildContext context) {
    final unlocked = game.skillUnlocked(skill);
    final active = game.skillActive(skill.id);
    final cdLeft = game.skillCooldownLeft(skill.id);
    final cdTotal = game.skillCooldown(skill);
    final ready = game.skillReady(skill);
    final cdRatio = cdTotal.inMilliseconds == 0
        ? 0.0
        : cdLeft.inMilliseconds / cdTotal.inMilliseconds;

    String label;
    if (!unlocked) {
      label = '${skill.unlockFloor}층';
    } else if (active) {
      label = '${game.skillActiveLeft(skill.id).inSeconds + 1}초';
    } else if (!ready) {
      label = cdLeft.inSeconds >= 60
          ? '${(cdLeft.inSeconds / 60).ceil()}분'
          : '${cdLeft.inSeconds + 1}초';
    } else {
      label = skill.name.split(' ').last;
    }

    final face = !unlocked
        ? Pal.stone
        : Color.lerp(Color.lerp(skill.color, Pal.timberLight, 0.3)!, Pal.edge,
            ready || active ? 0.0 : 0.55)!;
    const lip = 4.0;
    return Tooltip(
      message: '${skill.name}: ${skill.description}'
          '${unlocked ? '' : ' (지하 ${skill.unlockFloor}층 도달 시 해금)'}',
      child: GestureDetector(
        onTap: ready ? () => game.useSkill(skill) : null,
        child: Column(
          children: [
            SizedBox(
              width: size,
              height: size + lip,
              child: Stack(
                children: [
                  // 아래 입술
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: size,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color.lerp(face, Pal.edge, 0.5),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: Pal.edge, width: 2),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: active ? lip - 1 : 0,
                    height: size,
                    child: Container(
                      decoration: BoxDecoration(
                        color: face,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                            color: active ? Pal.text : Pal.edge, width: 2),
                      ),
                      foregroundDecoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: Border(
                            top: BorderSide(
                                color: Colors.white.withValues(alpha: 0.35),
                                width: 2)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (unlocked && !ready && !active)
                            Positioned(
                              left: 0,
                              right: 0,
                              top: 0,
                              height: (size - 4) * cdRatio,
                              child: Container(
                                  color: Pal.edge.withValues(alpha: 0.55)),
                            ),
                          ArtIcon(unlocked ? skill.id : 'lock',
                              size: size * 0.62, dim: !unlocked),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 1),
            OutlineText(label,
                size: 11,
                color: ready ? Pal.text : Pal.textDim,
                strokeWidth: 2.5),
          ],
        ),
      ),
    );
  }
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

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Pal.edge.withValues(alpha: 0.7), Pal.edge.withValues(alpha: 0)],
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _Arrow(
                  left: true,
                  onTap: game.canGoDown ? game.goDown : null,
                  tooltip: '위층'),
              Expanded(
                child: Column(
                  children: [
                    OutlineText('지하 ${s.floor}층',
                        size: 21,
                        color: boss ? const Color(0xFFFF8A6E) : Pal.text),
                    const SizedBox(height: 1),
                    Text(boss ? '${biome.name} · 보스' : biome.name,
                        style: const TextStyle(color: Pal.textDim, fontSize: 12)),
                  ],
                ),
              ),
              _Arrow(
                  left: false,
                  onTap: game.canGoUp ? game.goUp : null,
                  tooltip: '아래층'),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const SizedBox(width: 8),
              Expanded(
                child: timeLeft != null
                    ? SlotBar(
                        value: (timeLeft / game.bossTimeLimit).clamp(0.0, 1.0),
                        color: timeLeft / game.bossTimeLimit > 0.3
                            ? Pal.lamp
                            : Pal.ruby,
                        height: 18,
                        label: '보스 ${timeLeft.clamp(0, 999).toStringAsFixed(1)}초')
                    : Row(children: [
                        for (var i = 0; i < game.rocksNeeded; i++)
                          Container(
                            width: 9,
                            height: 9,
                            margin: const EdgeInsets.only(right: 3),
                            decoration: BoxDecoration(
                              color: cleared || i < s.rocksBrokenOnFloor
                                  ? Pal.lamp
                                  : Pal.edge.withValues(alpha: 0.6),
                              border: Border.all(color: Pal.edge, width: 1.5),
                            ),
                          ),
                        const SizedBox(width: 4),
                        if (cleared)
                          const Text('골드 모으는 중',
                              style: TextStyle(color: Pal.textDim, fontSize: 11)),
                      ]),
              ),
              GestureDetector(
                onTap: () => game.setAutoAdvance(!s.autoAdvance),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(6, 3, 8, 3),
                  decoration: BoxDecoration(
                    color: Pal.edge.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: Pal.edge, width: 2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: s.autoAdvance ? Pal.moss : Pal.stone,
                          border: Border.all(color: Pal.edge, width: 1),
                          boxShadow: s.autoAdvance
                              ? const [BoxShadow(color: Pal.moss, blurRadius: 6)]
                              : null,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text('자동 진행',
                          style: TextStyle(
                              color: s.autoAdvance ? Pal.text : Pal.textDim,
                              fontSize: 12)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
        ],
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  final bool left;
  final VoidCallback? onTap;
  final String tooltip;
  const _Arrow({required this.left, required this.onTap, required this.tooltip});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            child: Icon(left ? Icons.chevron_left : Icons.chevron_right,
                size: 30,
                color: onTap == null ? Pal.stone : Pal.text,
                shadows: const [Shadow(color: Pal.edge, offset: Offset(0, 2))]),
          ),
        ),
      );
}

class _HpBar extends StatelessWidget {
  final double ratio;
  final BigNumber hp;
  final BigNumber max;
  final bool boss;
  const _HpBar(
      {required this.ratio, required this.hp, required this.max, required this.boss});

  @override
  Widget build(BuildContext context) => SlotBar(
        value: ratio,
        height: 20,
        color: boss ? Pal.ruby : Pal.moss,
        label: '${hp.format()} / ${max.format()}',
      );
}

/// 채굴 화면 아래 목표 안내 (튜토리얼 + 반복 목표). 양피지 띠.
class GoalBanner extends StatelessWidget {
  final GameController game;
  final VoidCallback onClaim;
  const GoalBanner({super.key, required this.game, required this.onClaim});

  @override
  Widget build(BuildContext context) {
    final g = game.goal;
    final done = game.goalComplete;
    final reward = game.goalReward;
    return GestureDetector(
      onTap: done ? onClaim : null,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 5, 8, 5),
        decoration: const BoxDecoration(
          color: Pal.parchment,
          border: Border(
            top: BorderSide(color: Pal.edge, width: 3),
            bottom: BorderSide(color: Pal.edge, width: 3),
          ),
        ),
        child: Row(
          children: [
            GlyphIcon(Glyph.flag,
                size: 20, color: done ? Pal.mossDeep : Pal.ruby),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(g.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Pal.ink, fontSize: 14)),
                  Text(
                      !done && g.hint != null
                          ? g.hint!
                          : '${game.goalProgress} / ${g.target}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: Pal.ink.withValues(alpha: 0.6), fontSize: 11)),
                ],
              ),
            ),
            if (done)
              SizedBox(
                width: 108,
                child: ChunkyButton(
                  height: 32,
                  color: Pal.moss,
                  onPressed: onClaim,
                  child: reward.isZero
                      ? const Text('유물 받기')
                      : Row(mainAxisSize: MainAxisSize.min, children: [
                          const CoinIcon(size: 14),
                          const SizedBox(width: 4),
                          Flexible(child: Text(reward.format())),
                        ]),
                ),
              )
            else
              SizedBox(
                width: 60,
                child: SlotBar(
                    value: game.goalProgress / g.target,
                    color: Pal.lampDeep,
                    height: 10),
              ),
          ],
        ),
      ),
    );
  }
}
