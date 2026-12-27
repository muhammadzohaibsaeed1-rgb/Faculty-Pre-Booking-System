import 'package:faculty_pre_booking/features/extras/popups.dart';
import 'package:faculty_pre_booking/features/notifications/domain/entities/app_notification.dart';
import 'package:flutter_test/flutter_test.dart';

AppNotification _n(String id, {bool read = false}) => AppNotification(
    id: id,
    userId: 'u',
    title: 't',
    body: 'b',
    type: 'info',
    isRead: read);

void main() {
  test('pops only new unread alerts, never on first load', () {
    expect(newAlerts(null, [_n('a')]), isEmpty);
    final fresh = newAlerts({'a'}, [_n('a'), _n('b'), _n('c', read: true)]);
    expect(fresh.map((n) => n.id), ['b']);
  });
}
