import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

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
  final _effectsRepaint = ValueNotifier<int>(0);

  double _swing = 0; // 곡괭이 휘두르기 0..1
  double _flash = 0;
  double _shake = 0;
  Offset _rockCenter = Offset.zero;
  double _rockSize = 200;
  Rect _chestRect = Rect.zero;
  Rect _skillZone = Rect.zero;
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
      p.velocity += Offset(0, 900 * dt);
      p.position += p.velocity * dt;
    }
    _particles.removeWhere((p) => p.age >= p.life);
    _effectsRepaint.value++;
    setState(() {});
  }

  void _addText(FloatingText t) {
    _texts.add(t);
    if (_texts.length > 40) _texts.removeAt(0);
  }

  void _onEvent(GameEvent e) {
    if (!mounted) return;
    final biome = Balance.biomeFor(game.state.floor);
    switch (e) {
      case RockBrokenEvent(:final gold, :final wasBoss, :final wasGolden):
        _burst(_rockCenter, wasBoss || wasGolden ? 40 : 18, [
          if (wasGolden) ...[Colors.amber, Colors.yellowAccent, Colors.white]
          else ...[biome.rockLight, biome.rockDark, Colors.amber],
        ]);
        _addText(FloatingText(
          '+${gold.format()}',
          _rockCenter + Offset(0, -_rockSize * 0.35),
          Colors.amberAccent,
          wasBoss || wasGolden ? 30 : 22,
          life: 1.2,
        ));
        sound.play(Sfx.breakRock, volume: 0.7);
        sound.play(wasGolden ? Sfx.sparkle : Sfx.coin, volume: 0.5);
      case RockSpawnedEvent(:final golden, :final boss):
        if (golden) {
          sound.play(Sfx.sparkle, volume: 0.6);
          _addText(FloatingText('황금 바위!', _rockCenter - Offset(0, _rockSize * 0.55),
              Colors.yellowAccent, 24,
              life: 1.4));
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
          crit ? Colors.orangeAccent : Colors.lightBlueAccent,
          crit ? 20 : 15,
          life: 0.6,
        ));
        sound.play(Sfx.tap, volume: 0.35);
      case FeverEvent(:final started):
        if (started) {
          sound.play(Sfx.fever, volume: 0.8);
          _shake = 12;
          _addText(FloatingText('피버! 공격력 x${feverDamageMultiplier.toStringAsFixed(0)}',
              _rockCenter - Offset(0, _rockSize * 0.6), Colors.deepOrangeAccent, 30,
              life: 1.5));
        }
      case SkillUsedEvent(:final skill):
        sound.play(Sfx.skill, volume: 0.8);
        _addText(FloatingText(skill.name, _rockCenter - Offset(0, _rockSize * 0.6),
            skill.color, 28,
            life: 1.4));
      default:
        break;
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
        _burst(_chestRect.center, 30, [Colors.amber, Colors.yellowAccent, Colors.white]);
        _addText(FloatingText(reward.label, _chestRect.center, Colors.yellowAccent, 22,
            life: 1.6));
        widget.onChestOpened(reward);
      }
      return;
    }
    final result = game.tap();
    _swing = 1;
    _flash = 1;
    _shake = result.crit ? 10 : 4;
    final pos = p + Offset((_rng.nextDouble() - 0.5) * 30, -20);
    _addText(FloatingText(
      result.crit ? '치명타! ${result.damage.format()}' : result.damage.format(),
      pos,
      result.crit ? Colors.orangeAccent : Colors.white,
      result.crit ? 28 : 20,
    ));
    final biome = Balance.biomeFor(game.state.floor);
    _burst(
      _rockCenter + Offset(_rockSize * 0.25, -_rockSize * 0.1),
      result.crit ? 8 : 4,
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
                          Colors.deepOrange.withValues(
                              alpha: 0.30 + 0.12 * math.sin(_time * 10)),
                        ],
                        stops: const [0.55, 1],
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
    return Column(
      children: [
        Icon(Icons.local_fire_department,
            size: 22,
            color: active
                ? Color.lerp(Colors.orange, Colors.yellow, (math.sin(time * 12) + 1) / 2)
                : Colors.white54),
        const SizedBox(height: 4),
        Container(
          width: 14,
          height: math.max(40, height),
          decoration: BoxDecoration(
            color: Colors.black54,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: Colors.black, width: 1.5),
          ),
          alignment: Alignment.bottomCenter,
          child: FractionallySizedBox(
            heightFactor: value.clamp(0.0, 1.0),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                gradient: const LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Colors.deepOrange, Colors.amber],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(active ? 'FEVER' : '피버',
            style: TextStyle(
                color: active ? Colors.amber : Colors.white60, fontSize: 11)),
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

    return Tooltip(
      message: '${skill.name}: ${skill.description}'
          '${unlocked ? '' : ' (지하 ${skill.unlockFloor}층 도달 시 해금)'}',
      child: GestureDetector(
        onTap: ready ? () => game.useSkill(skill) : null,
        child: Column(
          children: [
            SizedBox(
              width: size,
              height: size,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: unlocked
                          ? skill.color.withValues(alpha: ready || active ? 0.9 : 0.35)
                          : Colors.black45,
                      border: Border.all(
                          color: active ? Colors.white : Colors.black54,
                          width: active ? 3 : 2),
                      boxShadow: [
                        if (ready)
                          BoxShadow(
                              color: skill.color.withValues(alpha: 0.7),
                              blurRadius: 12),
                      ],
                    ),
                  ),
                  if (unlocked && !ready && !active)
                    SizedBox(
                      width: size - 6,
                      height: size - 6,
                      child: CircularProgressIndicator(
                        value: cdRatio,
                        strokeWidth: 3,
                        color: Colors.white70,
                      ),
                    ),
                  Icon(unlocked ? skill.icon : Icons.lock,
                      color: unlocked ? Colors.black87 : Colors.white38,
                      size: size * 0.5),
                ],
              ),
            ),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    shadows: [Shadow(color: Colors.black, blurRadius: 3)])),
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
    const textStyle = TextStyle(color: Colors.white, fontSize: 19);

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
                    style: const TextStyle(color: Colors.white, fontSize: 12),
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
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 11)),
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
                shadows: [Shadow(color: Colors.black, blurRadius: 3)])),
      ],
    );
  }
}

/// 화면 상단 목표 안내 (튜토리얼 + 반복 목표).
class GoalBanner extends StatelessWidget {
  final GameController game;
  final VoidCallback onClaim;
  const GoalBanner({super.key, required this.game, required this.onClaim});

  @override
  Widget build(BuildContext context) {
    final g = game.goal;
    final done = game.goalComplete;
    final reward = game.goalReward;
    return Material(
      color: done ? const Color(0xFF3B5323) : const Color(0xFF2A211B),
      child: InkWell(
        onTap: done ? onClaim : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 10, 6),
          child: Row(
            children: [
              Icon(done ? Icons.check_circle : Icons.flag,
                  size: 20, color: done ? Colors.lightGreenAccent : Colors.amber),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('목표: ${g.text}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 14)),
                    if (!done && g.hint != null)
                      Text(g.hint!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white60, fontSize: 11))
                    else
                      Text('${game.goalProgress} / ${g.target}',
                          style: const TextStyle(color: Colors.white60, fontSize: 11)),
                  ],
                ),
              ),
              if (done)
                FilledButton(
                  onPressed: onClaim,
                  style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      backgroundColor: Colors.lightGreen),
                  child: reward.isZero
                      ? const Text('유물 받기')
                      : IconValue(AppIcons.gold, Colors.black87, reward.format()),
                )
              else
                SizedBox(
                  width: 54,
                  child: LinearProgressIndicator(
                    value: game.goalProgress / g.target,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
