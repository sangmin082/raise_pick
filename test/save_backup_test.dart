import 'package:flutter_test/flutter_test.dart';
import 'package:raise_pick/game/game_state.dart';
import 'package:raise_pick/game/save_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('본 세이브가 깨지면 백업에서 불러온다', () async {
    SharedPreferences.setMockInitialValues({});
    final saves = SaveService();
    await saves.save(GameState()..floor = 7);
    await saves.save(GameState()..floor = 9); // 7층 세이브가 백업으로
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('raise_pick_save_v1', '{"floor": 9, 깨진 데이터');

    final loaded = await saves.load();
    expect(loaded?.floor, 7);
  });

  test('깨진 세이브는 백업을 덮어쓰지 않는다', () async {
    SharedPreferences.setMockInitialValues({});
    final saves = SaveService();
    await saves.save(GameState()..floor = 5);
    await saves.save(GameState()..floor = 6);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('raise_pick_save_v1', '깨짐');
    await saves.save(GameState()..floor = 8); // 깨진 것은 백업으로 옮기지 않음

    await prefs.setString('raise_pick_save_v1', '또 깨짐');
    expect((await saves.load())?.floor, 5);
  });
}
