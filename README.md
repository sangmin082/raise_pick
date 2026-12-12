# ⛏️ 곡괭이 키우기 (raise_pick)

바위를 탭해 광석을 캐고, 곡괭이를 강화·진화시켜 더 깊은 광산으로 내려가는 **방치형 클리커 모바일 게임**입니다.
Flutter 로 만들었고 iOS / Android / Web 에서 동작합니다.

## 게임 시스템

| 시스템 | 내용 |
|---|---|
| 탭 채굴 | 바위 HP, 데미지 숫자, 파편 이펙트, 치명타(확률·배율), 진동 |
| 곡괭이 강화 | 레벨마다 공격력 증가, 25레벨마다 ×2 마일스톤 |
| 곡괭이 진화 | 나무 → 돌 → 구리 → 철 → 금 → 루비 → 다이아 → 미스릴 → 아다만티움 → 오리하르콘 → 별빛 → 공허 (12단계, 단계마다 ×3) |
| 광산 | 층당 바위 10개, 10층마다 보스(30초 제한, 실패 시 한 층 후퇴), 25층마다 지형 변경(9종) |
| 광부 | 8종 자동 채굴 유닛, 25레벨마다 ×2 |
| 오프라인 보상 | 접속하지 않은 동안 자동 채굴 골드의 50% (최대 8시간) |
| 환생 | 50층부터 가능. 고대 룬 획득 → 보유 룬당 +10%, 룬 스킬 6종 |
| 업적 | 14개 계열, 하나당 공격력 +3% |
| 일일 퀘스트 | 매일 3개, 골드 보상 |
| 부스트 / 상점 | 광고 보고 2배 부스트 30분, 광고 제거·영구 2배·스타터 팩, 구매 복원 |
| 피버 | 연타하면 게이지가 차고, 가득 차면 10초간 데미지 x3 |
| 황금 바위 | 3% 확률로 등장, 골드 x10 |
| 보물상자 | 70~150초마다 화면을 가로질러 날아감. 7초 안에 탭하면 골드 / 피버 / 부스트 |
| 액티브 스킬 | 연타 폭풍(15층), 미다스의 손(30층, 골드 x3), 광부 독려(45층, 자동 채굴 x5). 쿨타임 있음 |
| 목표 배너 | 처음 16단계 튜토리얼 목표 + 이후 끝없는 층 목표. 달성 시 보상 받기 |
| 환생 힌트 | 진행이 막히면(90초간 새 층 없음, 보스 2연속 실패) 환생을 권유 |
| 출석 보상 | 7일 순환, 하루 빠져도 연속 기록 유지. 7일째 룬 + 유물 |
| 유물 | 12종, 보스 처치 시 25% 확률 드롭(첫 보스는 확정), 최대 10레벨. 드롭 확률 화면에 공개 |
| 스킨 | 곡괭이 스킨 7종, 업적 조건으로 해금 |
| 주말 이벤트 | 토·일요일 골드 x2 |
| 사운드 | 효과음 11종 + BGM (`tool/gen_sounds.py` 로 생성, 저작권 문제 없음). 웹은 첫 탭 이후 재생 |
| 알림 | 창고가 가득 찼을 때, 출석 보상 받을 때 로컬 알림 (Android/iOS) |
| 공유·백업 | 기록 카드 이미지 공유, 백업 코드로 기기 이동 |

## 실행

```bash
flutter pub get
flutter run                 # 연결된 기기/시뮬레이터
flutter run -d chrome       # 웹
flutter test                # 단위 테스트 + 밸런스 시뮬레이션
```

웹 빌드(CDN 없이 모든 리소스 포함):

```bash
flutter build web --release --no-web-resources-cdn
```

## 폴더 구조

```
lib/
  core/big_number.dart        큰 수 (1.23K, M, B, T, aa, ab, …) — double 범위를 넘어도 동작
  data/balance.dart           ★ 밸런스 수치 전부 (비용·HP·골드 공식, 곡괭이 단계, 광부, 지형, 룬 스킬)
  data/achievements.dart      업적 목록
  game/game_state.dart        저장되는 상태 + JSON 직렬화
  game/game_controller.dart   게임 규칙 전체 (UI 와 분리 → 테스트·시뮬레이션에서 그대로 사용)
  game/save_service.dart      로컬 저장 (shared_preferences)
  data/content.dart           스킬·피버·유물·출석·스킨·목표 정의
  services/monetization.dart  광고·결제 인터페이스 + 테스트용 Mock + 구매 지급
  services/admob.dart         AdMob 보상형 광고
  services/store_iap.dart     인앱 결제 (구매·복원)
  services/analytics.dart     분석·리더보드 인터페이스 (현재 디버그 로그)
  services/sound.dart         효과음·BGM
  services/notifications.dart 로컬 알림
  ui/dialogs.dart             출석·유물·환생 힌트·공유·백업 대화상자
tool/gen_sounds.py            효과음·BGM 생성 스크립트 (numpy)
tool/render_icon_test.dart    앱 아이콘·시작 화면 이미지 생성
docs/                         스토어 문구, 개인정보처리방침, 스크린샷
  ui/mine_view.dart           채굴 화면 (Ticker, 이펙트, 보스 타이머)
  ui/painters.dart            바위·곡괭이·동굴 배경을 코드로 그림 (이미지 에셋 없음)
  ui/panels/                  곡괭이 / 광부 / 환생 / 퀘스트 / 상점 탭
test/
  big_number_test.dart
  game_controller_test.dart
  balance_simulation_test.dart  가상 플레이어로 진행 속도 검증
  features_test.dart            피버·상자·스킬·유물·출석·목표·백업 등
  anti_cheat_and_purchase_test.dart  시계 조작 방지, 구매·복원 지급
```

## 밸런스 조정

`lib/data/balance.dart` 의 숫자를 바꾼 뒤 시뮬레이션을 돌려 진행 속도를 확인합니다.

```bash
flutter test test/balance_simulation_test.dart
```

초당 5번 탭하고 매초 가장 효율 좋은 업그레이드를 사는 가상 플레이어 기준 현재 결과:

| 플레이 시간 | 1분 | 10분 | 30분 | 1시간 | 3시간 |
|---|---|---|---|---|---|
| 도달 층 | 21 | 51 | 60 (환생 가능) | 70 | 80 |

환생 후 2회차는 30분 만에 80층에 도달합니다(룬 12개). 시뮬레이션은 스킬·상자·목표 보상도 사용합니다. 실제 플레이어는 오프라인 보상·퀘스트·부스트가 더해져 이보다 빠릅니다.

## 광고·결제

- 모바일(Android/iOS)은 **실제 AdMob 보상형 광고**와 **스토어 인앱 결제**(`in_app_purchase`)를 씁니다. 웹은 가짜 광고·결제.
- 광고 ID 를 넣지 않으면 Google 공식 **테스트 광고**가 나옵니다 (실수로 본인 광고를 눌러 계정이 정지되는 일을 막음).
- 모바일에서도 가짜로 테스트하려면 `flutter run --dart-define=MOCK_MONETIZATION=true`
- 상점에 **구매 복원** 버튼이 있고, 스타터 팩은 복원 시 광고 제거만 되돌려 받습니다.
- 기기 시계를 앞뒤로 돌려 오프라인 보상·출석·일일 퀘스트를 반복해서 받는 것을 막습니다 (시간은 앞으로만 인정).

## 출시용 빌드

```bash
flutter build appbundle --release \
  --dart-define=ADMOB_REWARDED_ANDROID=ca-app-pub-xxxxxxxx/yyyyyyyy   # Play 스토어 (.aab)
flutter build ipa --release \
  --dart-define=ADMOB_REWARDED_IOS=ca-app-pub-xxxxxxxx/zzzzzzzz       # App Store (macOS)
```

**Android 서명 키** (한 번만, 키 파일과 비밀번호는 절대 잃어버리면 안 됨):

```bash
keytool -genkey -v -keystore android/app/upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

`android/key.properties` (git 에 올라가지 않음):

```
storePassword=비밀번호
keyPassword=비밀번호
keyAlias=upload
storeFile=upload-keystore.jks
```

이 파일이 없으면 디버그 키로 서명되어 Play 스토어에 올릴 수 없습니다.

**GitHub Actions** (`.github/workflows/ci.yml`): 푸시할 때마다 분석·테스트 후 APK/AAB 와 웹 빌드를 만들어 Actions 탭에 올립니다.
저장소 Secrets 에 `ANDROID_KEYSTORE_BASE64`(`base64 -w0 upload-keystore.jks` 결과)와 `ANDROID_KEY_PROPERTIES`(위 파일 내용)를 넣으면 출시용으로 서명합니다.

**아이콘·시작 화면**: `tool/render_icon_test.dart` 가 게임 그림으로 아이콘을 그립니다. 바꾸려면

```bash
flutter test tool/render_icon_test.dart
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

**스토어 등록 자료**: `docs/store_listing.md` (설명 문구, 등급, 데이터 보안 답변), `docs/privacy_policy.md` (개인정보처리방침 초안), `docs/screenshots/` (1080x2160 스크린샷)

## 출시 전 할 일 (본인 계정이 필요한 것)

- [ ] **AdMob**: 앱 등록 → 앱 ID 를 `android/gradle.properties` 의 `admobAppId`, `ios/Flutter/*.xcconfig` 의 `ADMOB_APP_ID` 에 입력 → 보상형 광고 단위 ID 를 빌드 때 `--dart-define` 으로 전달
- [ ] **인앱 상품 등록**: Play Console / App Store Connect 에 `no_ads`, `permanent_double`, `starter_pack` 을 **비소모성**으로 등록 (가격은 스토어 값이 자동 표시됨)
- [ ] **번들 ID**: 현재 `com.raisepick.raise_pick` → 본인 도메인으로 변경 (스토어 등록 후에는 못 바꿈)
- [ ] **Android 서명 키** 생성 (위 참고)
- [ ] **iOS**: macOS + Xcode 에서 팀 선택, `cd ios && pod install`, Archive
- [ ] **개인정보처리방침** 빈칸 채워 웹에 공개 → 주소를 스토어에 등록
- [ ] **분석**: Firebase 프로젝트 생성 → `flutterfire configure` → `firebase_analytics` 로 `Analytics` 구현 → `main.dart` 의 `DebugAnalytics()` 교체 (이벤트 이름은 이미 코드에 있음)
- [ ] **리더보드**: Game Center / Play Games 에 리더보드(최고 층) 등록 → `games_services` 로 `Leaderboard` 구현 → `GameController(leaderboard: ...)` 로 전달
- [ ] **클라우드 저장**(선택): 지금은 백업 코드로 대체. Play Games 저장 게임 또는 Firebase 로 확장 가능
- [ ] **실기기 확인**: 광고(테스트 광고), 결제(라이선스 테스터 / TestFlight 샌드박스), 알림 권한과 예약 알림
- [ ] **영수증 서버 검증**(선택): 매출이 커지면 결제 영수증을 서버에서 확인

## 라이선스

- 한글 폰트 BM JUA: SIL Open Font License 1.1 (`assets/fonts/OFL.txt`)
