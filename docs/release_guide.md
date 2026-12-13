# 출시 가이드: 내가 직접 할 일

코드와 빌드 자동화는 끝났습니다. 아래는 **계정·결제·서명 정보가 필요해서 본인만 할 수 있는 일**입니다.
위에서부터 순서대로 하면 됩니다. 각 단계 옆 시간은 대략적인 소요 시간입니다.

- 앱 이름: 곡괭이 키우기
- 번들 ID / 패키지 이름: `com.raisepick.game` (다른 앱들과 같은 `com.이름.game` 규칙)
- 인앱 상품 ID: `com.raisepick.game.no_ads`, `com.raisepick.game.permanent_double`, `com.raisepick.game.starter_pack`

---

## 0단계. 브랜치를 main 에 합치기 (2분)

GitHub Actions 의 "Run workflow" 버튼은 **기본 브랜치(main)에 있는 워크플로만** 보입니다.

1. https://github.com/sangmin082/raise_pick 접속
2. `claude/pensive-edison-cni5ms` 브랜치로 Pull request 만들기 → Merge

---

## 1단계. iOS: 서명 시크릿 복사 (1분)

이미 다른 앱들에 쓰던 방식 그대로입니다.

1. https://github.com/sangmin082/ios-certificates/actions 접속
2. 왼쪽 **Provision app secrets** → **Run workflow**
3. `repo` 칸에 `raise_pick` 입력 → Run
4. 초록색 체크가 뜨면 raise_pick 저장소에 시크릿 5개가 들어간 것
   (ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8, MATCH_PASSWORD, MATCH_GIT_BASIC_AUTHORIZATION)

## 2단계. iOS: 첫 빌드 실행 → App Store Connect 에 앱 만들기 (5분 + 빌드 대기)

1. https://github.com/sangmin082/raise_pick/actions → **iOS TestFlight** → **Run workflow**
2. 첫 실행은 **"App Store Connect 준비" 단계에서 1분 만에 일부러 멈춥니다.** 번들 ID `com.raisepick.game` 를 등록한 뒤,
   App Store Connect 에 앱이 없다고 알려 주는 것입니다. 실행 화면의 **Summary** 에 입력할 값이 표로 나옵니다.
3. https://appstoreconnect.apple.com/apps → **+** → **신규 앱**
   - 플랫폼 iOS / 이름 `곡괭이 키우기` (이미 쓰이면 `곡괭이 키우기: 방치형 광산` 등) / 기본 언어 한국어
   - 번들 ID `com.raisepick.game` / SKU `com.raisepick.game` / 사용자 액세스 전체
4. 워크플로를 **다시 실행** → 이번에는 자동으로
   - 계정 관리자를 내부 테스터 그룹에 추가 (TestFlight 초대가 자동으로 감)
   - 인앱결제 3개 생성: 이름·설명·가격(5,500원 / 11,000원 / 3,300원)·판매 지역
   - 배포 프로파일을 만들어 ios-certificates 저장소에 커밋, 서명된 .ipa 빌드, TestFlight 업로드
5. 20~30분 뒤 성공하면, 10~30분 더 지나 TestFlight 에 빌드가 보입니다

## 3단계. iPhone 에서 테스트 (10분)

1. iPhone 에 **TestFlight** 앱 설치 → 메일로 온 초대 수락 → 설치
2. 빌드 상태가 "규정 준수 누락"이면 → "암호화 사용 안 함" 선택 (Info.plist 에 이미 넣어 둬서 보통 안 뜸)
3. 확인할 것
   - [ ] 소리, 진동, 배경음악
   - [ ] 상점 > 부스트 "광고 보기" → **Test Ad** 라고 적힌 광고가 나오면 정상
   - [ ] 알림 허용 창 → 앱을 끄고 기다리면 알림이 오는지
   - [ ] 공유하기, 백업 코드
   - [ ] 인앱결제: **사용자 및 액세스 > 샌드박스 > 테스터** 에서 테스트용 Apple ID 를 만들고, iPhone 설정 > App Store > 샌드박스 계정으로 로그인 후 구매 (돈 안 나감)

## 4단계. 유료 앱 계약 확인 (1분)

App Store Connect → **비즈니스**(계약, 세금 및 금융) → **유료 앱 계약**이 "활성"인지 확인.
다른 앱에서 이미 광고 제거 같은 인앱결제를 팔고 있다면 되어 있습니다. 이게 없으면 결제가 테스트에서도 안 됩니다.

## 5단계. 스토어 정보 올리기: "App Store 출시 준비" 워크플로 (5분)

1. https://github.com/sangmin082/raise_pick/actions → **App Store 출시 준비** → **Run workflow** (submit 은 끈 채로)
2. 자동으로 들어가는 것
   - 앱 이름·부제·설명·키워드·프로모션 텍스트 (`scripts/release.py` 안의 문구)
   - 개인정보처리방침 URL, 지원 URL (`docs/privacy_policy.md`, `docs/support.md` 의 GitHub 주소)
   - 카테고리 게임 > 캐주얼·시뮬레이션, 연령 등급 설문(전부 없음, 광고 있음), 콘텐츠 권리
   - 가격 무료, 판매 지역 전 세계 (중국 본토 제외)
   - 6.9형 스크린샷 4장 (`docs/screenshots/iphone/`), 저작권, 최신 빌드 연결
   - 인앱결제 3개의 심사 메모와 심사용 스크린샷
   - 앱 심사 메모 (영어), 연락처는 계정의 다른 앱에 저장된 것을 그대로 사용
3. 실행 화면의 **Summary** 에 "끝난 것 / 실패한 것" 이 나옵니다. 실패한 게 있으면 로그를 Claude 에게 보여 주세요.

## 6단계. 웹에서만 할 수 있는 것 (10분)

App Store Connect → 앱 → **앱 개인정보 보호** → 시작하기 (애플이 API 를 막아 둠)
- 데이터 수집함 → **식별자: 기기 ID**, **사용 데이터: 광고 데이터·제품 상호작용**, **진단: 충돌 데이터·성능 데이터**
- 각 항목 용도: **제3자 광고**(기기 ID·광고 데이터), **분석**(나머지). 사용자와 연결: 아니요. 추적: 아니요 (ATT 팝업을 쓰지 않음)
- 저장 후 **게시**

## 7단계. 심사 제출 (1분)

1. **App Store 출시 준비** 워크플로를 **submit 을 켜고** 다시 실행 → 인앱결제 3개와 앱 1.0 이 함께 심사에 들어갑니다
   - 또는 웹에서 버전 페이지 → "앱 내 구입" 칸에 3개 추가 → **심사에 추가** → 제출
2. 보통 1~2일. 통과하면 이메일이 오고, 자동 출시가 아니라면 **이 버전 출시** 를 누르면 공개됩니다.

## 8단계. AdMob (30분 + 승인 대기 며칠) — 심사 전후 언제든

1. https://admob.google.com 에서 **앱 > 앱 추가** 를 Android, iOS 각각 한 번씩
   - "앱이 스토어에 등록되어 있나요?" → 아직이면 **아니요** (출시 후 스토어와 연결)
2. 각 앱에서 **광고 단위 추가 > 보상형** → 이름 `boost`
3. 화면에 나온 ID 4개를 GitHub 시크릿에 넣기
   https://github.com/sangmin082/raise_pick/settings/secrets/actions → **New repository secret**
   | 이름 | 값 (예) | 어디서 |
   |---|---|---|
   | `ADMOB_APP_ID_IOS` | `ca-app-pub-1234...~5678` (물결표 `~`) | iOS 앱 설정 |
   | `ADMOB_REWARDED_IOS` | `ca-app-pub-1234.../9012` (슬래시 `/`) | iOS 광고 단위 |
   | `ADMOB_APP_ID_ANDROID` | `ca-app-pub-1234...~3456` | Android 앱 설정 |
   | `ADMOB_REWARDED_ANDROID` | `ca-app-pub-1234.../7890` | Android 광고 단위 |
   넣고 iOS TestFlight 를 다시 실행하면 진짜 광고가 들어갑니다. (넣기 전까지는 테스트 광고)
   진짜 광고로 1.0.1 을 내려면 버전 번호(`pubspec.yaml` 의 `version`)를 올려야 합니다. Claude 에게 부탁하세요.
4. **주의: 진짜 광고 ID 로 빌드한 앱에서 본인이 광고를 누르면 계정이 정지될 수 있습니다.**
   테스트할 때는 AdMob > 설정 > **테스트 기기** 에 본인 폰을 등록하세요.
5. **app-ads.txt**: 다른 앱들에 쓰는 `sangmin082.github.io` 의 app-ads.txt 에 이 앱의 줄이 이미 들어 있는지 확인
   (같은 AdMob 계정이면 한 줄로 모든 앱이 커버됩니다)

---

## 9단계. Android: 업로드 키 만들기 (10분)

Java 가 설치된 PC (Android Studio 가 있으면 이미 있음) 터미널에서:

```bash
keytool -genkey -v -keystore upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

- 비밀번호 2번, 이름 등은 아무렇게나 (영문)
- **`upload-keystore.jks` 와 비밀번호를 클라우드 드라이브·비밀번호 관리자에 꼭 백업.** 잃어버리면 Play 고객센터에 키 재설정 요청을 해야 함

GitHub 시크릿 2개 등록 (https://github.com/sangmin082/raise_pick/settings/secrets/actions):

| 이름 | 값 |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | macOS: `base64 -i upload-keystore.jks \| pbcopy` 후 붙여넣기<br>Windows PowerShell: `[Convert]::ToBase64String([IO.File]::ReadAllBytes("upload-keystore.jks")) \| Set-Clipboard` |
| `ANDROID_KEY_PROPERTIES` | 아래 4줄 (비밀번호만 바꿔서) |

```
storePassword=내비밀번호
keyPassword=내비밀번호
keyAlias=upload
storeFile=upload-keystore.jks
```

이후 main 에 푸시하면 Actions 의 **CI** 실행 결과 맨 아래 Artifacts 에 `android` (APK + AAB) 가 생깁니다.

## 10단계. Google Play Console (1~2시간 + 테스트 기간)

1. https://play.google.com/console 개발자 계정 (없으면 25달러 1회, 신분 확인 며칠)
2. **앱 만들기**: 이름 곡괭이 키우기, 기본 언어 한국어, 게임, 무료
3. **⚠ 2023년 11월 이후 만든 개인 계정이면**: 프로덕션 출시 전에 **비공개 테스트에 테스터 12명 이상이 14일 연속 참여**해야 합니다.
   - 테스트 > 비공개 테스트 > 트랙 만들기 → 테스터 이메일 12명 이상 (지인, 가족)
   - 이 기간을 가장 먼저 시작해 두는 것이 전체 일정에서 제일 중요
   - 조직(사업자) 계정이거나 오래된 계정이면 해당 없음
4. **AAB 올리기**: 테스트 > 내부 테스트 > 새 버전 → 9단계의 `app-release.aab` 업로드
   - "Play 앱 서명" 사용 동의 (구글이 최종 서명, 우리 키는 업로드용)
5. **인앱 상품** (AAB 를 한 번 올려야 메뉴가 열림): 수익 창출 > 제품 > **인앱 상품** → 3개 → 활성화
   | 제품 ID | 이름 | 가격 | 설명 |
   |---|---|---|---|
   | `com.raisepick.game.no_ads` | 광고 제거 | 5,500원 | 광고 없이 모든 광고 보상을 바로 받아요 |
   | `com.raisepick.game.permanent_double` | 영구 2배 | 11,000원 | 공격력, 자동 채굴, 골드가 영구히 2배 |
   | `com.raisepick.game.starter_pack` | 스타터 팩 | 3,300원 | 2배 부스트 4시간 + 광고 제거 |
6. **라이선스 테스트**: 설정 > 라이선스 테스트 에 본인 Gmail 추가 → 테스트 결제가 무료로 됨
7. **앱 콘텐츠** (왼쪽 메뉴 맨 아래, 전부 채워야 출시 가능)
   - 개인정보처리방침: https://github.com/sangmin082/raise_pick/blob/main/docs/privacy_policy.md
   - 광고: **예, 광고가 포함되어 있습니다**
   - 앱 액세스: 제한 없음
   - 콘텐츠 등급: 설문 (폭력·도박 등 전부 아니요) → 전체이용가
   - 타겟층: **13세 이상**만 선택 (아동을 포함하면 가족 정책과 광고 제한이 붙음)
   - 데이터 보안: `docs/store_listing.md` 의 표대로
   - 광고 ID: **예**, 용도 "광고 또는 마케팅", "분석"
   - 정부·금융·건강 앱: 아니요
8. **스토어 등록정보**: `docs/store_listing.md` 문구, 아이콘 `assets/icon/icon.png` (512x512 로 줄여서),
   그래픽 이미지 1024x500 `docs/screenshots/android/feature_graphic.png`, 스크린샷 `docs/screenshots/android/`
9. 비공개 테스트 14일 후 → **프로덕션** → 새 버전 → 검토 제출 (보통 1~7일)

---

## 11단계. 그 밖에 알아둘 것

- **업데이트 출시**: `pubspec.yaml` 의 `version: 1.0.0+1` 에서 앞자리(1.0.0)를 올리고 main 에 푸시
  - 빌드 번호(+뒤)는 Actions 실행 번호가 자동으로 들어감
  - iOS 는 `git tag v1.0.1 && git push --tags` 로도 TestFlight 업로드가 시작됨
- **세금·사업자**: 인앱 결제 수익이 생기면 종합소득세 신고 대상. 사업자 등록·통신판매업 신고가 필요한지는 세무사에게 한 번 확인 권장
- **영수증 위조 방지**: 지금은 기기에서만 결제를 확인합니다. 매출이 커지면 서버 검증 추가를 고려
- **유럽(EEA) 출시 시**: AdMob > 개인정보 보호 및 메시지에서 GDPR 동의 메시지를 만들고, 앱에 동의 팝업(UMP) 코드를 추가해야 함. 한국만 출시하면 필요 없음
- **Firebase 분석·리더보드**: 프로젝트를 만들어 주면 연결해 드릴 수 있음 (README "출시 전 할 일")
