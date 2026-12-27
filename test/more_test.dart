import 'package:faculty_pre_booking/features/appointments/domain/entities/appointment.dart';
import 'package:faculty_pre_booking/features/extras/more.dart';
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
      purpose: 'a, b',
      status: status,
    );

void main() {
  test('calendar file has the meeting times and escaped text', () {
    final ics = icsFor(_at('2026-12-28', AppointmentStatus.approved));
    expect(ics, contains('DTSTART:20261228T100000'));
    expect(ics, contains('DTEND:20261228T103000'));
    expect(ics, contains(r'DESCRIPTION:a\, b'));
  });

  test('month report counts only this month', () {
    final r = monthReport([
      _at('2026-12-01', AppointmentStatus.completed),
      _at('2026-12-02', AppointmentStatus.cancelled),
      _at('2027-01-02', AppointmentStatus.completed),
    ], DateTime(2026, 12, 27));
    expect([r.total, r.completed, r.cancelled, r.noShow], [2, 1, 1, 0]);
    expect(r.busiest, 'F');
  });
}
