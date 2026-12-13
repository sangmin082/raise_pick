import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

enum Sfx { tap, crit, breakRock, coin, sparkle, boss, fanfare, skill, fever, fail, click }

/// 효과음·BGM. 소리는 `tool/gen_sounds.py` 로 만든 WAV 파일.
///
/// 어떤 기기·브라우저에서 재생이 실패해도 게임은 멈추지 않도록 모든 오류를 삼킨다.
class SoundService {
  final _pools = <String, AudioPool>{};
  final _rng = math.Random();
  AudioPlayer? _bgm;
  bool _ready = false;
  bool sfxOn = true;
  bool musicOn = true;
  bool _bgmStarted = false;
  final _lastPlayed = <Sfx, int>{};

  static const _files = {
    'tap1': 4, 'tap2': 4, 'tap3': 4, 'crit': 3, 'break': 3, 'coin': 3,
    'sparkle': 2, 'boss': 1, 'fanfare': 1, 'skill': 1, 'fever': 1,
    'fail': 1, 'click': 2,
  };

  /// 같은 소리를 너무 자주 겹쳐 틀지 않도록 하는 최소 간격(ms).
  static const _minGapMs = {Sfx.tap: 45, Sfx.coin: 60, Sfx.breakRock: 60};

  Future<void> init() async {
    try {
      await AudioPlayer.global.setAudioContext(AudioContextConfig(
        focus: AudioContextConfigFocus.mixWithOthers,
        respectSilence: true, // iOS 무음 스위치를 따른다
      ).build());
    } catch (_) {}
    final mode = kIsWeb ? PlayerMode.mediaPlayer : PlayerMode.lowLatency;
    for (final e in _files.entries) {
      try {
        _pools[e.key] = await AudioPool.create(
          source: AssetSource('sounds/${e.key}.wav'),
          maxPlayers: e.value,
          playerMode: mode,
        );
      } catch (e) {
        debugPrint('효과음 로드 실패: $e');
      }
    }
    _ready = true;
  }

  void play(Sfx sfx, {double volume = 1}) {
    if (!sfxOn || !_ready) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final gap = _minGapMs[sfx];
    if (gap != null && now - (_lastPlayed[sfx] ?? 0) < gap) return;
    _lastPlayed[sfx] = now;
    final name = switch (sfx) {
      Sfx.tap => 'tap${_rng.nextInt(3) + 1}',
      Sfx.crit => 'crit',
      Sfx.breakRock => 'break',
      Sfx.coin => 'coin',
      Sfx.sparkle => 'sparkle',
      Sfx.boss => 'boss',
      Sfx.fanfare => 'fanfare',
      Sfx.skill => 'skill',
      Sfx.fever => 'fever',
      Sfx.fail => 'fail',
      Sfx.click => 'click',
    };
    _pools[name]?.start(volume: volume).catchError((_) => () async {});
  }

  /// 브라우저는 사용자가 한 번 탭한 뒤에야 소리를 허용하므로 첫 탭에서 부른다.
  Future<void> startMusic() async {
    if (!musicOn || _bgmStarted) return;
    _bgmStarted = true;
    try {
      _bgm ??= AudioPlayer()..setReleaseMode(ReleaseMode.loop);
      await _bgm!.setVolume(0.35);
      await _bgm!.play(AssetSource('sounds/bgm.wav'));
    } catch (e) {
      _bgmStarted = false;
      debugPrint('BGM 재생 실패: $e');
    }
  }

  Future<void> stopMusic() async {
    _bgmStarted = false;
    try {
      await _bgm?.pause();
    } catch (_) {}
  }

  Future<void> setMusic(bool on) async {
    musicOn = on;
    on ? await startMusic() : await stopMusic();
  }
}

/// 테스트용: 아무 소리도 내지 않음.
class SilentSoundService extends SoundService {
  @override
  Future<void> init() async {}
  @override
  void play(Sfx sfx, {double volume = 1}) {}
  @override
  Future<void> startMusic() async {}
}
