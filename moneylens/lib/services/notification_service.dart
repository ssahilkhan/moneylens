import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/goal.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    await _plugin.initialize(settings);
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      final granted = await android.requestNotificationsPermission();
      return granted ?? false;
    }
    return true;
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'goal_deadlines',
      'Goal Deadlines',
      channelDescription: 'Notifications for financial goal deadlines',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.show(id, title, body, details);
  }

  Future<void> scheduleGoalDeadlineNotification(Goal goal) async {
    if (goal.deadline == null || goal.id == null) return;
    final daysLeft = goal.deadline!.difference(DateTime.now()).inDays;
    if (daysLeft < 0 || daysLeft > 30) return;

    await showNotification(
      id: goal.id!.hashCode,
      title: '${goal.emoji ?? '🎯'} Goal Deadline Approaching',
      body: 'Only $daysLeft days left for "${goal.title}"! You\'re ${(goal.progress * 100).toInt()}% there.',
    );
  }

  Future<void> checkGoalDeadlines(List<Goal> goals) async {
    await requestPermission();
    for (final goal in goals) {
      await scheduleGoalDeadlineNotification(goal);
    }
  }
}