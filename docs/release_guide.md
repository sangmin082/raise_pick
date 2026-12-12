# 출시 가이드: 내가 직접 할 일

코드와 빌드 자동화는 끝났습니다. 아래는 **계정·결제·서명 정보가 필요해서 본인만 할 수 있는 일**입니다.
위에서부터 순서대로 하면 됩니다. 각 단계 옆 시간은 대략적인 소요 시간입니다.

- 앱 이름: 곡괭이 키우기
- 번들 ID / 패키지 이름: `com.raisepick.game` (다른 앱들과 같은 `com.이름.game` 규칙)
- 인앱 상품 ID: `no_ads`, `permanent_double`, `starter_pack`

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

## 2단계. iOS: 첫 빌드 실행 (20~30분, 대부분 기다리기)

1. https://github.com/sangmin082/raise_pick/actions → **iOS TestFlight** → **Run workflow**
2. 이 첫 실행이 자동으로 하는 일
   - Apple Developer 에 번들 ID `com.raisepick.game` 등록
   - 배포 프로파일을 만들어 ios-certificates 저장소에 커밋 (`[fastlane] Updated appstore...` 커밋이 생김)
   - 서명된 .ipa 빌드
3. **App Store Connect 에 앱이 아직 없으면 마지막 "업로드" 단계에서 실패합니다. 정상입니다.** 3단계 후 다시 실행하세요.

## 3단계. App Store Connect 에 앱 만들기 (5분)

1. https://appstoreconnect.apple.com → **앱** → 왼쪽 위 **+** → **신규 앱**
2. 입력
   - 플랫폼: iOS
   - 이름: `곡괭이 키우기` (이미 누가 쓰고 있으면 `곡괭이 키우기: 방치형 광산` 등)
   - 기본 언어: 한국어
   - 번들 ID: `com.raisepick.game` (2단계가 등록한 것. 목록에 없으면 2단계 로그 확인)
   - SKU: `raisepick`
   - 사용자 액세스: 전체 액세스
3. 2단계의 워크플로를 **다시 실행** → 성공하면 10~30분 뒤 TestFlight 탭에 빌드가 보입니다

## 4단계. iPhone 에서 테스트 (10분)

1. App Store Connect → 앱 → **TestFlight** → 내부 테스트 → **+** 로 그룹 만들고 본인 이메일 추가
2. 빌드 상태가 "규정 준수 누락"이면 → "암호화 사용 안 함" 선택 (Info.plist 에 이미 넣어 둬서 보통 안 뜸)
3. iPhone 에 **TestFlight** 앱 설치 → 초대 수락 → 설치
4. 확인할 것
   - [ ] 소리, 진동, 배경음악
   - [ ] 상점 > 부스트 "광고 보기" → **Test Ad** 라고 적힌 광고가 나오면 정상
   - [ ] 알림 허용 창 → 앱을 끄고 기다리면 알림이 오는지
   - [ ] 공유하기, 백업 코드

## 5단계. iOS 인앱 결제 등록 (30분)

**먼저 계약이 필요합니다.** 이게 없으면 결제가 테스트에서도 동작하지 않습니다.

1. App Store Connect → **비즈니스**(계약, 세금 및 금융) → **유료 앱 계약** 상태가 "활성"인지 확인
   - 다른 앱에서 이미 유료 상품을 팔고 있다면 되어 있을 것. 아니면 은행 계좌·세금 정보 입력
2. 앱 → **수익화 > 앱 내 구입** → **+** 를 3번
   | 유형 | 참조 이름 | 제품 ID | 가격 | 표시 이름 | 설명 |
   |---|---|---|---|---|---|
   | 비소모성 | 광고 제거 | `no_ads` | 5,500원 | 광고 제거 | 광고 없이 모든 광고 보상을 바로 받아요 |
   | 비소모성 | 영구 2배 | `permanent_double` | 11,000원 | 영구 2배 | 공격력, 자동 채굴, 골드 영구 2배 |
   | 비소모성 | 스타터 팩 | `starter_pack` | 3,300원 | 스타터 팩 | 2배 부스트 4시간 + 광고 제거 |
3. 각 상품에 **심사용 스크린샷** 1장 (상점 탭 화면 캡처) 넣기
4. 샌드박스 테스트: **사용자 및 액세스 > 샌드박스 > 테스터** 에서 테스트용 Apple ID 만들기
   → iPhone 설정 > App Store > 샌드박스 계정 로그인 → TestFlight 앱에서 구매해 보기 (돈 안 나감)
5. **첫 인앱 상품은 앱 버전과 같이 심사에 제출해야 합니다** (7단계에서 버전 페이지의 "앱 내 구입" 칸에 3개 추가)

## 6단계. AdMob (30분 + 승인 대기 며칠)

1. https://admob.google.com 가입 (Google 계정), 국가·시간대·결제 정보 입력
2. **앱 > 앱 추가** 를 Android, iOS 각각 한 번씩
   - "앱이 스토어에 등록되어 있나요?" → 아직이면 **아니요** (출시 후 스토어와 연결)
   - 앱 이름: 곡괭이 키우기
3. 각 앱에서 **광고 단위 추가 > 보상형** → 이름 `boost`
   - 보상: 1, 보상 항목 `boost` (게임 코드는 이 값을 쓰지 않음)
4. 화면에 나온 ID 4개를 GitHub 시크릿에 넣기
   https://github.com/sangmin082/raise_pick/settings/secrets/actions → **New repository secret**
   | 이름 | 값 (예) | 어디서 |
   |---|---|---|
   | `ADMOB_APP_ID_IOS` | `ca-app-pub-1234...~5678` (물결표 `~`) | iOS 앱 설정 |
   | `ADMOB_REWARDED_IOS` | `ca-app-pub-1234.../9012` (슬래시 `/`) | iOS 광고 단위 |
   | `ADMOB_APP_ID_ANDROID` | `ca-app-pub-1234...~3456` | Android 앱 설정 |
   | `ADMOB_REWARDED_ANDROID` | `ca-app-pub-1234.../7890` | Android 광고 단위 |
   넣고 다시 빌드하면 자동으로 진짜 광고가 들어갑니다. (넣기 전까지는 테스트 광고)
5. **주의: 진짜 광고 ID 로 빌드한 앱에서 본인이 광고를 누르면 계정이 정지될 수 있습니다.**
   테스트할 때는 AdMob > 설정 > **테스트 기기** 에 본인 폰을 등록하세요.
6. **app-ads.txt** (출시 후, 광고 수익을 제대로 받으려면 필요)
   - AdMob > 앱 > app-ads.txt 에 나온 한 줄을 복사
   - 스토어에 적은 "웹사이트" 도메인의 맨 위 경로에 `app-ads.txt` 로 올려야 함
   - 가장 쉬운 방법: GitHub 에 `sangmin082.github.io` 라는 공개 저장소를 만들고 `app-ads.txt` 파일을 올린 뒤 Settings > Pages 켜기
     → 스토어 웹사이트 칸에 `https://sangmin082.github.io` 입력

## 7단계. 개인정보처리방침 공개 (10분)

스토어 두 곳 모두 URL 이 필수입니다.

1. `docs/privacy_policy.md` 의 [대괄호] 채우기 (시행일, 이름, 연락 이메일)
2. 공개 방법 (raise_pick 저장소가 공개 저장소라 GitHub Pages 를 바로 쓸 수 있음)
   - 저장소 Settings > **Pages** > Source: Deploy from a branch, Branch: `main`, 폴더 `/docs` → Save
   - 몇 분 뒤 `https://sangmin082.github.io/raise_pick/privacy_policy` 에서 열림 → 이 주소를 스토어에 입력
   - (6단계에서 `sangmin082.github.io` 저장소를 만들었다면 주소가 그쪽 도메인 아래로 잡힘)

## 8단계. App Store 심사 제출 (1시간)

App Store Connect → 앱 → **iOS 앱 1.0 준비 중** 페이지

1. **스크린샷**: 6.9형 디스플레이 칸에 `docs/screenshots/iphone/` 4장 드래그 (1320x2868, 다른 크기는 자동)
   - iPad 는 지원 안 하도록 설정해 두어서 iPad 스크린샷은 필요 없음
2. **프로모션 텍스트 / 설명 / 키워드**: `docs/store_listing.md` 복사
   - 키워드(100자): `방치형,클리커,광산,곡괭이,키우기,탭,RPG,채굴,오프라인,힐링`
3. **지원 URL**: 7단계 주소 또는 GitHub 저장소 주소
4. **빌드**: 4단계에서 테스트한 빌드 선택
5. **앱 내 구입**: 5단계 상품 3개 추가
6. **앱 정보** 탭
   - 카테고리: 게임 > 캐주얼, 보조: 시뮬레이션
   - 연령 등급: 설문에 전부 "없음" (도박 시뮬레이션도 "없음") → 4+
   - 콘텐츠 권한: 제3자 콘텐츠 없음
7. **앱 개인정보 보호** 탭: `docs/store_listing.md` 의 "App Store 앱 개인정보 보호 답변" 대로
   - 데이터 수집함 → 식별자(기기 ID), 사용 데이터(제품 상호작용, 광고 데이터), 진단
   - 용도: 제3자 광고, 분석. 사용자와 연결 안 됨. 추적: 아니요 (ATT 팝업을 쓰지 않으므로)
   - 개인정보처리방침 URL: 7단계 주소
8. **가격 및 사용 가능 여부**: 무료, 국가 선택 (처음엔 대한민국만 해도 됨)
9. **앱 심사 정보**: 연락처, 메모에 "로그인 필요 없음. 광고는 상점 탭 > 부스트에서 확인 가능" 정도
10. **심사에 추가** → 제출 (보통 1~2일)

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
5. **인앱 상품** (AAB 를 한 번 올려야 메뉴가 열림): 수익 창출 > 제품 > **인앱 상품** → 3개 (ID·가격은 5단계 표와 동일) → 활성화
6. **라이선스 테스트**: 설정 > 라이선스 테스트 에 본인 Gmail 추가 → 테스트 결제가 무료로 됨
7. **앱 콘텐츠** (왼쪽 메뉴 맨 아래, 전부 채워야 출시 가능)
   - 개인정보처리방침: 7단계 URL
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
