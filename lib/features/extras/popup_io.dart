import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Android / iOS: system notification through the local notifications plugin.
Future<bool> askPopupPermission() async {
  final s = await FirebaseMessaging.instance.requestPermission();
  return s.authorizationStatus == AuthorizationStatus.authorized;
}

Future<void> showPopup(int id, String title, String body) =>
    FlutterLocalNotificationsPlugin().show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
            'appointments', 'Appointment updates',
            importance: Importance.high, priority: Priority.high),
        iOS: DarwinNotificationDetails(),
      ),
    );
