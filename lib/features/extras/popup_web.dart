import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Web: the browser's own notification pop-up.
Future<bool> askPopupPermission() async {
  final answer = await web.Notification.requestPermission().toDart;
  return answer.toDart == 'granted';
}

Future<void> showPopup(int id, String title, String body) async {
  if (web.Notification.permission != 'granted') return;
  web.Notification(title, web.NotificationOptions(body: body));
}
