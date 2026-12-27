import 'package:faculty_pre_booking/features/appointments/domain/entities/appointment.dart';
import 'package:faculty_pre_booking/features/extras/extras.dart';
import 'package:flutter_test/flutter_test.dart';

Appointment _at(String date, AppointmentStatus status) => Appointment(
      id: 'x',
      studentId: 's',
      facultyId: 'f',
      studentName: 'S',
      facultyName: 'F',
      date: date,
      startTime: '10:00',
      endTime: '10:30',
      purpose: 'p',
      status: status,
    );

void main() {
  final now = DateTime(2026, 12, 27, 17);

  test('reminds only about approved meetings in the next 24 hours', () {
    final due = dueSoon([
      _at('2026-12-28', AppointmentStatus.approved),
      _at('2026-12-28', AppointmentStatus.pending),
      _at('2026-12-30', AppointmentStatus.approved),
      _at('2026-12-27', AppointmentStatus.approved),
    ], now);
    expect(due.map((a) => a.date), ['2026-12-28']);
    expect(due.length, 1);
  });
}
