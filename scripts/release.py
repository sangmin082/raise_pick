#!/usr/bin/env python3
"""App Store 출시 준비: 스토어 정보·가격·판매 지역·연령 등급·스크린샷·인앱결제 심사 정보를
App Store Connect에 올리고, --submit이면 심사에 제출한다.

    python3 scripts/release.py --bundle-id com.raisepick.game [--submit]

스크린샷은 docs/screenshots/iphone/ 의 PNG(1320×2868, 6.9형)를 이름 순서대로 올린다.
환경 변수: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH
"""

import argparse
import base64
import hashlib
import json
import pathlib
import re
import urllib.error
import urllib.request

import asc
from asc import ApiError, EXCLUDED_TERRITORIES

ROOT = pathlib.Path(__file__).resolve().parent.parent
REPO = "https://github.com/sangmin082/raise_pick"
DOCS = REPO + "/blob/main/docs"
PRIVACY_URL = DOCS + "/privacy_policy.md"
SUPPORT_URL = DOCS + "/support.md"
MARKETING_URL = "https://sangmin082.github.io"
COPYRIGHT = "2026 sangmin082"
STORE_NAME = "곡괭이 키우기"

LOCALES = {
    "ko": {
        "subtitle": "톡톡 캐고 쑥쑥 키우는 방치형 광산",
        # 업데이트할 때마다 바꾼다 (첫 버전에는 쓰이지 않음)
        "whatsNew": "· 상점의 광고 제거·영구 2배·스타터 팩을 이제 구매할 수 있어요\n· 구매가 더 안정적으로 처리되고, 구매 즉시 저장돼요\n· 저장 데이터 보호를 강화했어요\n· 설정에 문의·개인정보처리방침 메뉴를 추가했어요",
        "promotionalText": "탭 한 번에 바위가 와장창! 곡괭이를 12단계로 진화시키고, 보스를 부수고, 유물을 모아 끝없는 광산 깊은 곳으로.",
        "keywords": "방치형,클리커,키우기,광산,곡괭이,탭,채굴,RPG,강화,진화,오프라인,환생,보스",
        "description": """탭 한 번에 바위가 부서지는 짜릿한 손맛!
바위를 두드려 광석을 캐고, 모은 골드로 곡괭이를 강화하세요.
나무 곡괭이에서 시작해 돌, 구리, 철, 금, 루비, 다이아, 미스릴… 그리고 전설의 '공허' 곡괭이까지 12단계로 진화합니다.

■ 쉬워요
- 화면을 톡톡 누르기만 하면 끝
- 광부를 고용하면 손을 떼도 자동으로 채굴
- 앱을 꺼 둔 동안에도 광부들이 골드를 모아 둬요

■ 손맛이 살아 있어요
- 연타하면 피버 게이지가 차고, 피버 동안 데미지 3배
- 3% 확률로 나타나는 황금 바위, 골드 10배
- 화면을 날아다니는 보물상자를 잡아라
- 연타 폭풍, 미다스의 손, 광부 독려 스킬

■ 깊이 들어갈수록 새로워요
- 25층마다 바뀌는 9가지 광산 지형
- 10층마다 등장하는 보스, 30초 안에 부숴라
- 보스가 떨어뜨리는 유물 12종 수집
- 막히면 환생! 고대 룬으로 더 강해져서 다시 시작

■ 매일 할 거리
- 7일 출석 보상 (하루 빠져도 끊기지 않아요)
- 매일 바뀌는 일일 퀘스트 3개
- 주말엔 골드 2배 이벤트
- 업적, 곡괭이 스킨 7종

■ 부담 없어요
- 오프라인 플레이 가능, 계정 가입 필요 없음
- 유물 드롭 확률을 게임 안에서 모두 공개
- 광고는 원할 때만 보는 보상형 광고""",
    },
}

REVIEW_NOTES = """No account or login is needed. The app works offline.

How to play: tap the rock in the middle of the screen to mine it. Gold buys pickaxe upgrades (bottom panel, "곡괭이" tab) and miners ("광부" tab) that mine automatically. Every 10th floor has a boss with a 30-second timer.

In-app purchases (all non-consumable) are in the "상점" (Shop) tab at the bottom right: "광고 제거" (Remove Ads), "영구 2배" (Permanent 2x) and "스타터 팩" (Starter Pack). "구매 복원" (Restore Purchases) is in the same tab.

Ads: rewarded ads only, never forced. They play only when the player taps "광고 보기" (Watch ad) on "2배 부스트" (2x boost) in the Shop tab or chooses to double the offline reward. There are no banner or interstitial ads.

Relics drop for free from bosses. There are no paid random items; drop rates are shown in the "환생·유물" (Prestige/Relics) tab."""

SCREENSHOT_DIR = ROOT / "docs" / "screenshots" / "iphone"
IAP_SCREENSHOT = SCREENSHOT_DIR / "4_shop.png"

AGE_RATING = {
    "alcoholTobaccoOrDrugUseOrReferences": "NONE", "contests": "NONE", "gamblingSimulated": "NONE",
    "gunsOrOtherWeapons": "NONE", "medicalOrTreatmentInformation": "NONE", "profanityOrCrudeHumor": "NONE",
    "sexualContentGraphicAndNudity": "NONE", "sexualContentOrNudity": "NONE", "horrorOrFearThemes": "NONE",
    "matureOrSuggestiveThemes": "NONE", "violenceCartoonOrFantasy": "NONE", "violenceRealistic": "NONE",
    "violenceRealisticProlongedGraphicOrSadistic": "NONE",
    "gambling": False, "unrestrictedWebAccess": False, "lootBox": False, "advertising": True,
    "ageAssurance": False, "healthOrWellnessTopics": False, "messagingAndChat": False,
    "parentalControls": False, "userGeneratedContent": False,
}

done, failed = [], []


def call(method, path, params=None, body=None):
    return asc.call(method, path, params, body, soft=True)


def step(label, fn):
    try:
        result = fn()
        done.append(label)
        print(f"완료: {label}")
        return result
    except ApiError as e:
        failed.append(label)
        print(f"::warning::{label} 실패: {str(e)[:500]}")
        if "associated" in str(e):
            for found in sorted(set(re.findall(r'"(?:code|detail)" : "([^"]+)"', str(e)))):
                print(f"  원인: {found}")
    except Exception as e:  # 한 단계가 죽어도 나머지는 계속한다
        failed.append(label)
        print(f"::warning::{label} 실패: {type(e).__name__}: {str(e)[:300]}")
    return None


def ref(kind, ident):
    return {"data": {"type": kind, "id": ident}}


# ---------------------------------------------------------------- 파일 올리기

def upload(kind, attributes, relationships, path):
    """예약 → 조각 올리기 → 확정"""
    data = path.read_bytes()
    made = call("POST", f"/v1/{kind}", body={"data": {
        "type": kind,
        "attributes": {"fileName": path.name, "fileSize": len(data), **attributes},
        "relationships": relationships,
    }})["data"]
    for op in made["attributes"]["uploadOperations"]:
        req = urllib.request.Request(op["url"], data=data[op["offset"]:op["offset"] + op["length"]],
                                     method=op["method"])
        for header in op.get("requestHeaders") or []:
            req.add_header(header["name"], header["value"])
        try:
            urllib.request.urlopen(req).read()
        except urllib.error.HTTPError as e:
            raise ApiError(f"{path.name} 올리기 실패 ({e.code})")
    call("PATCH", f"/v1/{kind}/{made['id']}", body={"data": {
        "type": kind, "id": made["id"],
        "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()},
    }})
    return made["id"]


# ---------------------------------------------------------------- 단계들

def app_version():
    """pubspec.yaml 의 version (1.0.1+1 → 1.0.1)"""
    text = (ROOT / "pubspec.yaml").read_text()
    return re.search(r"^version:\s*([0-9.]+)", text, re.M).group(1)


def editable_version(app_id, target):
    """target 버전을 고칠 수 있는 상태로 돌려준다. 없으면 만든다. 돌려주는 값: (버전, 첫 버전인지)"""
    versions = call("GET", f"/v1/apps/{app_id}/appStoreVersions",
                    {"filter[platform]": "IOS", "limit": 20})["data"]
    states = ("PREPARE_FOR_SUBMISSION", "READY_FOR_REVIEW", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY")
    first = not any(v["attributes"].get("versionString") != target for v in versions)
    for v in versions[:3]:
        a = v["attributes"]
        print(f"버전 상태: {a.get('versionString')} {a.get('appVersionState') or a.get('appStoreState')}")
    for version in versions:
        state = version["attributes"].get("appVersionState") or version["attributes"].get("appStoreState")
        if state in states:
            if version["attributes"].get("versionString") != target:
                call("PATCH", f"/v1/appStoreVersions/{version['id']}", body={"data": {
                    "type": "appStoreVersions", "id": version["id"], "attributes": {"versionString": target}}})
                print(f"고칠 수 있는 버전의 번호를 {target}(으)로 바꿨습니다")
            return version, first
    if any(v["attributes"].get("versionString") == target for v in versions):
        raise ApiError(f"버전 {target}은(는) 이미 심사 중이거나 출시됐습니다 — pubspec.yaml 의 version 을 올리세요")
    made = call("POST", "/v1/appStoreVersions", body={"data": {
        "type": "appStoreVersions",
        "attributes": {"platform": "IOS", "versionString": target},
        "relationships": {"app": ref("apps", app_id)},
    }})["data"]
    print(f"새 버전 {target}을(를) 만들었습니다")
    return made, first


def set_version_texts(version_id, first):
    """버전 현지화(설명·키워드·지원 URL). 돌려주는 값: locale → 현지화 ID"""
    existing = {loc["attributes"]["locale"]: loc["id"] for loc in call(
        "GET", f"/v1/appStoreVersions/{version_id}/appStoreVersionLocalizations", {"limit": 50})["data"]}
    ids = {}
    for locale, text in LOCALES.items():
        attributes = {"description": text["description"], "keywords": text["keywords"],
                      "promotionalText": text["promotionalText"], "supportUrl": SUPPORT_URL,
                      # AdMob 이 app-ads.txt 를 찾는 개발자 웹사이트
                      "marketingUrl": MARKETING_URL}
        if not first:
            attributes["whatsNew"] = text["whatsNew"]
        # 계정의 기본 한국어 로케일이 ko가 아니라 ko-KR로 잡혀 있을 수도 있다
        match = next((key for key in existing if key == locale or key.split("-")[0] == locale), None)

        def apply(locale=locale, attributes=attributes, match=match):
            if match:
                call("PATCH", f"/v1/appStoreVersionLocalizations/{existing[match]}", body={"data": {
                    "type": "appStoreVersionLocalizations", "id": existing[match], "attributes": attributes}})
                return existing[match]
            return call("POST", "/v1/appStoreVersionLocalizations", body={"data": {
                "type": "appStoreVersionLocalizations",
                "attributes": {"locale": locale, **attributes},
                "relationships": {"appStoreVersion": ref("appStoreVersions", version_id)},
            }})["data"]["id"]

        ids[locale] = step(f"스토어 설명({locale})", apply)
    return ids


def set_app_info(app_id):
    infos = call("GET", f"/v1/apps/{app_id}/appInfos")["data"]
    info = next((i for i in infos if (i["attributes"].get("state") or i["attributes"].get("appStoreState"))
                 not in ("READY_FOR_DISTRIBUTION", "READY_FOR_SALE")), infos[0])
    info_id = info["id"]

    step("카테고리(게임 › 캐주얼·시뮬레이션)", lambda: call("PATCH", f"/v1/appInfos/{info_id}", body={"data": {
        "type": "appInfos", "id": info_id,
        "relationships": {
            "primaryCategory": ref("appCategories", "GAMES"),
            "primarySubcategoryOne": ref("appCategories", "GAMES_CASUAL"),
            "primarySubcategoryTwo": ref("appCategories", "GAMES_SIMULATION"),
        }}}))

    def localizations():
        locs = call("GET", f"/v1/appInfos/{info_id}/appInfoLocalizations", {"limit": 50})["data"]
        for loc in locs:
            locale = loc["attributes"]["locale"]
            text = LOCALES.get(locale) or LOCALES.get(locale.split("-")[0])
            if not text:
                continue
            attributes = {"subtitle": text["subtitle"], "privacyPolicyUrl": PRIVACY_URL, "name": STORE_NAME}
            try:
                call("PATCH", f"/v1/appInfoLocalizations/{loc['id']}", body={"data": {
                    "type": "appInfoLocalizations", "id": loc["id"], "attributes": attributes}})
            except ApiError:
                # 영어 이름이 이미 쓰이고 있으면 이름만 빼고 다시
                if "name" not in attributes:
                    raise
                attributes.pop("name")
                call("PATCH", f"/v1/appInfoLocalizations/{loc['id']}", body={"data": {
                    "type": "appInfoLocalizations", "id": loc["id"], "attributes": attributes}})
                print(f"::warning::앱 이름 '{STORE_NAME}'은 쓸 수 없어 기존 이름을 둡니다")
    step("앱 이름·부제·개인정보 처리방침 URL", localizations)

    def age_rating():
        declaration = call("GET", f"/v1/appInfos/{info_id}/ageRatingDeclaration")["data"]
        attributes = dict(AGE_RATING)
        for _ in range(len(AGE_RATING) + 20):
            try:
                call("PATCH", f"/v1/ageRatingDeclarations/{declaration['id']}", body={"data": {
                    "type": "ageRatingDeclarations", "id": declaration["id"], "attributes": attributes}})
                return
            except ApiError as e:
                text = str(e)
                # 새로 생긴 필수 항목은 '아니오'로 채우고, 이 API 버전에 없는 항목은 빼고 다시 보낸다
                required = [key for key in re.findall(r"value for the attribute '(\w+)'", text)
                            if key not in attributes]
                unknown = [key for key in attributes if re.search(rf"['\"/]{key}['\"]", text)]
                if required:
                    for key in required:
                        attributes[key] = False
                elif unknown:
                    for key in unknown:
                        # 예/아니오로 넣었는데 틀렸다면 단계형 항목이다
                        if attributes[key] is False and key not in AGE_RATING:
                            attributes[key] = "NONE"
                        else:
                            attributes.pop(key)
                else:
                    raise
        raise ApiError("연령 등급 항목을 맞추지 못했습니다")
    step("연령 등급 설문(해당 없음, 광고 있음)", age_rating)


def set_free_price(app_id):
    points = call("GET", f"/v1/apps/{app_id}/appPricePoints", {"filter[territory]": "KOR", "limit": 200})["data"]
    free = next(p for p in points if float(p["attributes"]["customerPrice"]) == 0)
    call("POST", "/v1/appPriceSchedules", body={
        "data": {"type": "appPriceSchedules", "relationships": {
            "app": ref("apps", app_id),
            "baseTerritory": ref("territories", "KOR"),
            "manualPrices": {"data": [{"type": "appPrices", "id": "${price}"}]},
        }},
        "included": [{"type": "appPrices", "id": "${price}", "attributes": {"startDate": None},
                      "relationships": {"appPricePoint": ref("appPricePoints", free["id"])}}],
    })


def territory_of(item):
    """territoryAvailability가 가리키는 지역 코드"""
    linked = ((item.get("relationships") or {}).get("territory") or {}).get("data")
    if linked:
        return linked["id"]
    try:
        raw = item["id"] + "=" * (-len(item["id"]) % 4)
        return json.loads(base64.b64decode(raw)).get("t")
    except Exception:
        return None


def set_availability(app_id, territories):
    """전 지역에서 팔되 EXCLUDED_TERRITORIES는 뺀다"""
    try:
        call("GET", f"/v1/apps/{app_id}/appAvailabilityV2")
        exists = True
    except ApiError:
        exists = False
    if not exists:
        call("POST", "/v2/appAvailabilities", body={
            "data": {"type": "appAvailabilities", "attributes": {"availableInNewTerritories": True},
                     "relationships": {
                         "app": ref("apps", app_id),
                         "territoryAvailabilities": {"data": [
                             {"type": "territoryAvailabilities", "id": "${" + t + "}"} for t in territories]},
                     }},
            "included": [{"type": "territoryAvailabilities", "id": "${" + t + "}",
                          "attributes": {"available": t not in EXCLUDED_TERRITORIES},
                          "relationships": {"territory": ref("territories", t)}} for t in territories],
        })
    # 만들어진 뒤의 실제 상태를 읽어서, 빠져야 할 지역이 켜져 있으면 끈다
    items = call("GET", f"/v2/appAvailabilities/{app_id}/territoryAvailabilities",
                 {"limit": 200, "include": "territory"})["data"]
    seen = set()
    for item in items:
        code = territory_of(item)
        if code in EXCLUDED_TERRITORIES:
            seen.add(code)
            if item["attributes"].get("available"):
                call("PATCH", f"/v1/territoryAvailabilities/{item['id']}", body={"data": {
                    "type": "territoryAvailabilities", "id": item["id"], "attributes": {"available": False}}})
    missing = EXCLUDED_TERRITORIES - seen
    if missing:
        raise ApiError(f"판매 지역 목록에서 {sorted(missing)}을(를) 확인하지 못했습니다 — 웹에서 확인해 주세요")
    after = call("GET", f"/v2/appAvailabilities/{app_id}/territoryAvailabilities",
                 {"limit": 200, "include": "territory"})["data"]
    on = [territory_of(i) for i in after if i["attributes"].get("available")]
    if EXCLUDED_TERRITORIES & set(on):
        raise ApiError("중국 본토가 아직 판매 지역에 있습니다")
    print(f"판매 지역 {len(on)}곳, 제외: {sorted(EXCLUDED_TERRITORIES)}")


def find_iaps(app_id, bundle_id):
    """IAPS 순서대로 인앱결제 ID 목록"""
    found = asc.find_iaps(app_id)
    ids = []
    for spec in asc.IAPS:
        product = found.get(bundle_id + spec["suffix"])
        if product is None:
            raise ApiError(f"{spec['name']} 인앱결제가 없습니다 (iOS TestFlight 워크플로가 만든다)")
        ids.append((spec, product["id"]))
    return ids


def set_iap_review(spec, iap):
    call("PATCH", f"/v2/inAppPurchases/{iap}", body={"data": {
        "type": "inAppPurchases", "id": iap,
        "attributes": {"reviewNote": f"Open the \"상점\" (Shop) tab at the bottom right of the screen. "
                                     f"The product \"{spec['name']}\" is listed there with its price. "
                                     f"\"구매 복원\" (Restore Purchases) is in the same tab."}}})
    try:
        old = call("GET", f"/v2/inAppPurchases/{iap}/appStoreReviewScreenshot")["data"]
        if old:
            return  # 이미 올렸다
    except ApiError:
        pass
    upload("inAppPurchaseAppStoreReviewScreenshots", {},
           {"inAppPurchaseV2": ref("inAppPurchases", iap)}, IAP_SCREENSHOT)


def attach_build(app_id, version_id, target):
    """target 버전으로 올라온, 처리가 끝난 가장 최근 빌드를 붙인다"""
    builds = call("GET", "/v1/builds", {"filter[app]": app_id, "filter[processingState]": "VALID",
                                        "filter[preReleaseVersion.version]": target,
                                        "sort": "-uploadedDate", "limit": 5})["data"]
    if not builds:
        recent = call("GET", "/v1/builds", {"filter[app]": app_id, "sort": "-uploadedDate", "limit": 5,
                                            "include": "preReleaseVersion"})
        versions = {i["id"]: i["attributes"].get("version") for i in recent.get("included") or []}
        for item in recent["data"]:
            pre = ((item.get("relationships") or {}).get("preReleaseVersion") or {}).get("data") or {}
            print(f"  최근 빌드 {item['attributes'].get('version')}: 버전 {versions.get(pre.get('id'), '?')}, "
                  f"처리 상태 {item['attributes'].get('processingState')}")
        raise ApiError(f"버전 {target}으로 처리가 끝난 빌드가 없습니다 — iOS TestFlight 를 돌리고 10~30분 뒤 다시 실행하세요")
    build = builds[0]
    call("PATCH", f"/v1/appStoreVersions/{version_id}/relationships/build", body=ref("builds", build["id"]))
    print(f"빌드 {build['attributes'].get('version')}을 붙였습니다")


def contact_from_other_apps(version_id):
    """같은 계정의 다른 앱에 저장된 심사 연락처를 가져온다(로그에는 찍지 않는다)"""
    keys = ("contactFirstName", "contactLastName", "contactPhone", "contactEmail")
    try:
        for app in call("GET", "/v1/apps", {"limit": 50})["data"]:
            for version in call("GET", f"/v1/apps/{app['id']}/appStoreVersions", {"limit": 5})["data"]:
                if version["id"] == version_id:
                    continue
                try:
                    found = call("GET", f"/v1/appStoreVersions/{version['id']}/appStoreReviewDetail")["data"]
                except ApiError:
                    continue
                if found and found["attributes"].get("contactPhone"):
                    print("심사 연락처는 계정의 다른 앱에 저장된 것을 그대로 씁니다")
                    return {key: found["attributes"][key] for key in keys if found["attributes"].get(key)}
    except ApiError:
        pass
    return {}


def set_review_detail(version_id):
    try:
        detail = call("GET", f"/v1/appStoreVersions/{version_id}/appStoreReviewDetail")["data"]
    except ApiError:
        detail = None
    attributes = {"demoAccountRequired": False, "notes": REVIEW_NOTES}
    if detail:
        call("PATCH", f"/v1/appStoreReviewDetails/{detail['id']}", body={"data": {
            "type": "appStoreReviewDetails", "id": detail["id"], "attributes": attributes}})
    else:
        # 연락처의 이름·이메일은 계정 소유자 것으로 채운다(로그에는 찍지 않는다). 전화번호는 웹에서 넣어야 한다
        users = call("GET", "/v1/users", {"limit": 200})["data"]
        owner = next((u["attributes"] for u in users if "ACCOUNT_HOLDER" in (u["attributes"].get("roles") or [])),
                     None)
        if owner:
            attributes.update({"contactFirstName": owner.get("firstName"), "contactLastName": owner.get("lastName"),
                               "contactEmail": owner.get("username")})
        attributes.update(contact_from_other_apps(version_id))
        if not attributes.get("contactPhone"):
            raise ApiError("심사 연락처 전화번호가 필요합니다 — App Store Connect의 '앱 심사 정보'에 연락처를 "
                           "한 번 저장한 뒤 이 워크플로를 다시 실행해 주세요")
        call("POST", "/v1/appStoreReviewDetails", body={"data": {
            "type": "appStoreReviewDetails", "attributes": attributes,
            "relationships": {"appStoreVersion": ref("appStoreVersions", version_id)},
        }})


def media_set(localization_id, kind, type_key, type_value, child):
    """스크린샷/미리보기 세트를 찾거나 만들고, 안에 든 것을 비운다"""
    sets = call("GET", f"/v1/appStoreVersionLocalizations/{localization_id}/{kind}", {"limit": 50})["data"]
    current = next((s for s in sets if s["attributes"].get(type_key) == type_value), None)
    if current is None:
        return call("POST", f"/v1/{kind}", body={"data": {
            "type": kind, "attributes": {type_key: type_value},
            "relationships": {"appStoreVersionLocalization": ref("appStoreVersionLocalizations", localization_id)},
        }})["data"]["id"]
    for old in call("GET", f"/v1/{kind}/{current['id']}/{child}", {"limit": 50})["data"]:
        call("DELETE", f"/v1/{child}/{old['id']}")
    return current["id"]


def upload_screenshots(localization_id):
    shots = sorted(SCREENSHOT_DIR.glob("*.png"))
    if not shots:
        raise ApiError(f"{SCREENSHOT_DIR}에 스크린샷이 없습니다")
    set_id = media_set(localization_id, "appScreenshotSets", "screenshotDisplayType", "APP_IPHONE_67",
                       "appScreenshots")
    for shot in shots:
        upload("appScreenshots", {}, {"appScreenshotSet": ref("appScreenshotSets", set_id)}, shot)
    print(f"스크린샷 {len(shots)}장")


def report_media(localization_id):
    """올린 스크린샷·미리보기를 애플이 처리했는지 본다"""
    for kind, child in (("appScreenshotSets", "appScreenshots"), ("appPreviewSets", "appPreviews")):
        for group in call("GET", f"/v1/appStoreVersionLocalizations/{localization_id}/{kind}", {"limit": 50})["data"]:
            states = []
            for item in call("GET", f"/v1/{kind}/{group['id']}/{child}", {"limit": 50})["data"]:
                delivery = item["attributes"].get("assetDeliveryState") or {}
                states.append(delivery.get("state") or "?")
                for error in delivery.get("errors") or []:
                    print(f"::warning::{child} 처리 오류: {error}")
            print(f"{child}: {states}")


def submit_iap(iap):
    state = call("GET", f"/v2/inAppPurchases/{iap}")["data"]["attributes"].get("state")
    print(f"인앱결제 상태: {state}")
    if state in ("WAITING_FOR_REVIEW", "IN_REVIEW", "APPROVED"):
        return
    call("POST", "/v1/inAppPurchaseSubmissions", body={"data": {
        "type": "inAppPurchaseSubmissions",
        "relationships": {"inAppPurchaseV2": ref("inAppPurchases", iap)}}})


def add_iap_to_submission(submission, iap):
    """API가 inAppPurchaseSubmissions를 거절할 때: 버전 제출 초안의 항목으로 넣어 본다"""
    errors = []
    for rel in ("inAppPurchaseV2", "inAppPurchase"):
        try:
            asc.call("POST", "/v1/reviewSubmissionItems", body={"data": {
                "type": "reviewSubmissionItems",
                "relationships": {"reviewSubmission": ref("reviewSubmissions", submission),
                                  rel: ref("inAppPurchases", iap)}}}, soft=True)
            print(f"초안에 인앱결제를 넣었습니다 ({rel})")
            return
        except ApiError as e:
            errors.append(f"{rel}: {str(e)[:300]}")
    raise ApiError(" / ".join(errors))


def draft_submission(app_id, version_id):
    """앱 버전을 넣은 심사 제출 초안(아직 제출 안 함)을 만들거나 찾는다"""
    open_states = "READY_FOR_REVIEW,UNRESOLVED_ISSUES"
    current = call("GET", "/v1/reviewSubmissions",
                   {"filter[app]": app_id, "filter[state]": open_states, "filter[platform]": "IOS"})["data"]
    if current:
        submission = current[0]["id"]
    else:
        submission = call("POST", "/v1/reviewSubmissions", body={"data": {
            "type": "reviewSubmissions", "attributes": {"platform": "IOS"},
            "relationships": {"app": ref("apps", app_id)}}})["data"]["id"]
    items = call("GET", f"/v1/reviewSubmissions/{submission}/items", {"limit": 50})["data"]
    if not items:
        call("POST", "/v1/reviewSubmissionItems", body={"data": {
            "type": "reviewSubmissionItems",
            "relationships": {"reviewSubmission": ref("reviewSubmissions", submission),
                              "appStoreVersion": ref("appStoreVersions", version_id)}}})
    return submission


def finish_submission(submission):
    result = call("PATCH", f"/v1/reviewSubmissions/{submission}", body={"data": {
        "type": "reviewSubmissions", "id": submission, "attributes": {"submitted": True}}})
    print(f"심사 제출 상태: {result['data']['attributes'].get('state')}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--bundle-id", required=True)
    parser.add_argument("--no-screenshots", action="store_true", help="스크린샷을 다시 올리지 않는다")
    parser.add_argument("--submit", action="store_true", help="준비가 끝나면 심사에 제출한다")
    parser.add_argument("--require-iaps", action="store_true",
                        help="인앱결제를 함께 넣지 못하면 앱 버전도 제출하지 않는다")
    parser.add_argument("--cancel-draft", action="store_true",
                        help="열려 있는 심사 제출 초안을 취소하고 끝낸다")
    args = parser.parse_args()

    app = asc.find_app(args.bundle_id)
    if app is None:
        raise SystemExit("::error::App Store Connect에 앱이 없습니다. 먼저 iOS TestFlight 워크플로의 안내를 따라 주세요")
    app_id = app["id"]

    if args.cancel_draft:
        drafts = call("GET", "/v1/reviewSubmissions", {"filter[app]": app_id, "filter[platform]": "IOS",
                      "filter[state]": "READY_FOR_REVIEW,UNRESOLVED_ISSUES"})["data"]
        for draft in drafts:
            step(f"제출 초안 취소({draft['id']})", lambda d=draft: call(
                "PATCH", f"/v1/reviewSubmissions/{d['id']}", body={"data": {
                    "type": "reviewSubmissions", "id": d["id"], "attributes": {"canceled": True}}}))
        print(f"열린 초안 {len(drafts)}개 처리")
        for v in call("GET", f"/v1/apps/{app_id}/appStoreVersions", {"filter[platform]": "IOS", "limit": 3})["data"]:
            a = v["attributes"]
            print(f"버전 상태: {a.get('versionString')} {a.get('appVersionState') or a.get('appStoreState')}")
        return

    target = app_version()
    version, first = step(f"버전 {target} 준비", lambda: editable_version(app_id, target)) or (None, True)
    territories = step("지역 목록", lambda: [t["id"] for t in call("GET", "/v1/territories", {"limit": 200})["data"]])

    step("콘텐츠 권리(제3자 콘텐츠 없음)", lambda: call("PATCH", f"/v1/apps/{app_id}", body={"data": {
        "type": "apps", "id": app_id,
        "attributes": {"contentRightsDeclaration": "DOES_NOT_USE_THIRD_PARTY_CONTENT"}}}))
    step("가격(무료)", lambda: set_free_price(app_id))
    if territories:
        step("판매 지역(중국 본토 제외)", lambda: set_availability(app_id, territories))
    set_app_info(app_id)

    iaps = step("인앱결제 3개 찾기", lambda: find_iaps(app_id, args.bundle_id)) or []
    for spec, iap in iaps:
        step(f"인앱결제 심사 메모·스크린샷({spec['name']})", lambda spec=spec, iap=iap: set_iap_review(spec, iap))
        step(f"인앱결제 상태 확인({spec['name']})", lambda iap=iap: print(
            f"인앱결제 상태({spec['name']}): " + str(call("GET", f"/v2/inAppPurchases/{iap}")["data"]["attributes"].get("state"))))

    localizations = {}
    if version:
        version_id = version["id"]
        step("저작권 표시", lambda: call("PATCH", f"/v1/appStoreVersions/{version_id}", body={"data": {
            "type": "appStoreVersions", "id": version_id, "attributes": {"copyright": COPYRIGHT}}}))
        localizations = set_version_texts(version_id, first)
        step("빌드 연결", lambda: attach_build(app_id, version_id, target))
        step("심사 메모·연락처", lambda: set_review_detail(version_id))
        if localizations.get("ko") and not args.no_screenshots:
            step("스크린샷(6.9형)", lambda: upload_screenshots(localizations["ko"]))
        if localizations.get("ko"):
            step("스크린샷 처리 상태", lambda: report_media(localizations["ko"]))
        if args.submit:
            # 처음 심사받는 인앱결제는 앱 버전과 같은 제출에 들어가야 한다:
            # 버전을 넣은 초안을 먼저 만들고 → 인앱결제를 제출하고 → 초안을 제출한다
            submission = step("심사 제출 초안(앱 버전)", lambda: draft_submission(app_id, version_id))
            iap_failed = []
            for spec, iap in iaps:
                before = len(failed)
                step(f"인앱결제 심사 제출({spec['name']})", lambda iap=iap: submit_iap(iap))
                if len(failed) > before and submission:
                    failed.pop()
                    step(f"인앱결제 초안 항목 추가({spec['name']})",
                         lambda iap=iap: add_iap_to_submission(submission, iap))
                if len(failed) > before:
                    iap_failed.append(spec["name"])
            if submission and iap_failed and args.require_iaps:
                print(f"::warning::인앱결제({', '.join(iap_failed)})를 넣지 못해 앱 버전 제출을 멈췄습니다. "
                      "App Store Connect 버전 페이지의 '앱 내 구입 및 구독'에 넣고 제출하세요 (초안은 만들어 둠)")
                failed.append("앱 버전 심사 제출 (인앱결제를 넣지 못해 멈춤)")
            elif submission:
                step("앱 버전 심사 제출", lambda: finish_submission(submission))

    lines = ["## App Store 출시 준비", "", f"앱 ID {app_id}", "", "### 끝난 것"]
    lines += [f"- {label}" for label in done]
    if failed:
        lines += ["", "### 실패한 것 (로그의 경고 참고)"] + [f"- {label}" for label in failed]
    lines += [
        "", "### 웹에서 직접 해야 하는 것 (API로 못 함)",
        "- **앱 개인정보 보호**(App Privacy) 설문: docs/store_listing.md 의 답변대로",
        "- **유료 앱 계약·세금·은행 정보** (인앱결제를 팔려면 필요)",
        "- 심사 연락처 전화번호가 없다는 경고가 있으면 **앱 심사 정보**에 한 번 저장",
    ]
    if not args.submit:
        lines.append("- 내용을 확인한 뒤 이 워크플로를 submit 켜고 다시 실행 (또는 웹에서 **심사에 추가 → 제출**)")
    asc.summary("\n".join(lines))


if __name__ == "__main__":
    main()
