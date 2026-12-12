import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// 로컬 알림 (서버 불필요). 앱이 백그라운드로 갈 때 예약하고, 돌아오면 모두 취소한다.
///
/// 하루 최대 2개: 오프라인 보상이 꽉 찼을 때, 다음 날 출석 보상.
class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _channel = AndroidNotificationDetails(
    'raise_pick_main',
    '게임 알림',
    channelDescription: '오프라인 보상과 출석 보상 알림',
    importance: Importance.defaultImportance,
  );
  static const _details = NotificationDetails(
    android: _channel,
    iOS: DarwinNotificationDetails(),
  );

  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> init() async {
    if (!supported) return;
    try {
      tzdata.initializeTimeZones();
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (e) {
      debugPrint('알림 초기화 실패: $e');
    }
  }

  /// 시스템 권한 요청. 허용되면 true.
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        return await ios.requestPermissions(alert: true, sound: true) ?? false;
      }
    } catch (e) {
      debugPrint('알림 권한 요청 실패: $e');
    }
    return false;
  }

  Future<void> scheduleAway({
    required DateTime offlineFullAt,
    required bool loginPending,
  }) async {
    if (!_ready) return;
    await cancelAll();
    final now = DateTime.now();
    try {
      if (offlineFullAt.isAfter(now.add(const Duration(minutes: 30)))) {
        await _schedule(1, offlineFullAt, '광부들이 창고를 꽉 채웠어요!',
            '쌓인 골드를 받으러 오세요 ⛏');
      }
      // 다음 날 저녁 7시 무렵 출석 알림 (오늘 이미 받았으면 내일 것)
      var next = DateTime(now.year, now.month, now.day, 19, 7);
      if (!loginPending || next.isBefore(now)) {
        next = next.add(const Duration(days: 1));
      }
      await _schedule(2, next, '오늘의 출석 보상이 기다려요', '7일째에는 고대 룬과 유물을 받아요');
    } catch (e) {
      debugPrint('알림 예약 실패: $e');
    }
  }

  Future<void> _schedule(int id, DateTime at, String title, String body) =>
      _plugin.zonedSchedule(
        id: id,
        scheduledDate: tz.TZDateTime.from(at.toUtc(), tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: body,
      );

  Future<void> cancelAll() async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
    } catch (_) {}
  }
}
