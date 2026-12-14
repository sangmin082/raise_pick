import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game_state.dart';

/// 로컬 저장. 기기 안에만 저장하며 클라우드 동기화는 하지 않는다.
///
/// 저장할 때마다 직전 세이브를 백업 칸에 옮겨 둔다. 본 세이브가 깨져 있으면
/// (저장 도중 앱이 꺼지는 등) 백업에서 불러와, 진행 상황이 통째로 날아가지 않게 한다.
class SaveService {
  static const _key = 'raise_pick_save_v1';
  static const _backupKey = 'raise_pick_save_v1_backup';

  Future<GameState?> load() async {
    final SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (e) {
      debugPrint('세이브 저장소 열기 실패: $e');
      return null;
    }
    for (final key in const [_key, _backupKey]) {
      try {
        final raw = prefs.getString(key);
        if (raw == null) continue;
        return GameState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (e) {
        debugPrint('세이브 불러오기 실패($key): $e');
      }
    }
    return null;
  }

  Future<void> save(GameState state) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final previous = prefs.getString(_key);
      if (previous != null && _readable(previous)) {
        await prefs.setString(_backupKey, previous);
      }
      await prefs.setString(_key, jsonEncode(state.toJson()));
    } catch (e) {
      debugPrint('세이브 실패: $e');
    }
  }

  static bool _readable(String raw) {
    try {
      return jsonDecode(raw) is Map<String, dynamic>;
    } catch (_) {
      return false;
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    await prefs.remove(_backupKey);
  }
}

/// 기기 변경용 백업 코드. 서버 없이 복사·붙여넣기로 진행 상황을 옮긴다.
class SaveCode {
  static const _prefix = 'RP1:';

  static String encode(GameState state) =>
      _prefix + base64Url.encode(utf8.encode(jsonEncode(state.toJson())));

  /// 잘못된 코드면 null.
  static GameState? decode(String code) {
    final text = code.trim();
    if (!text.startsWith(_prefix)) return null;
    try {
      final json = utf8.decode(base64Url.decode(text.substring(_prefix.length)));
      return GameState.fromJson(jsonDecode(json) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}
