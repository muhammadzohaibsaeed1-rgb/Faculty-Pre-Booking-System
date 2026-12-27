import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../appointments/domain/entities/appointment.dart';

/// A calendar file (.ics) for one meeting, in the viewer's local time.
String icsFor(Appointment a) {
  String at(String time) =>
      '${a.date.replaceAll('-', '')}T${time.replaceAll(':', '')}00';
  String esc(String s) => s
      .replaceAll(r'\', r'\\')
      .replaceAll('\n', r'\n')
      .replaceAll(',', r'\,')
      .replaceAll(';', r'\;');
  return [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Faculty Pre-Booking//EN',
    'BEGIN:VEVENT',
    'UID:${a.id}@faculty-prebooking',
    'DTSTAMP:${at(a.startTime)}',
    'DTSTART:${at(a.startTime)}',
    'DTEND:${at(a.endTime)}',
    'SUMMARY:${esc('Meeting with ${a.facultyName}')}',
    'DESCRIPTION:${esc(a.purpose)}',
    'END:VEVENT',
    'END:VCALENDAR',
    '',
  ].join('\r\n');
}

class CalendarButton extends StatelessWidget {
  const CalendarButton({super.key, required this.appointment});
  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    if (appointment.status != AppointmentStatus.approved) {
      return const SizedBox.shrink();
    }
    return TextButton.icon(
      icon: const Icon(Icons.calendar_month_outlined),
      label: const Text('Add to calendar'),
      onPressed: () => Share.shareXFiles([
        XFile.fromData(utf8.encode(icsFor(appointment)),
            mimeType: 'text/calendar', name: 'meeting.ics'),
      ], fileNameOverrides: const [
        'meeting.ics'
      ]),
    );
  }
}

/// Totals for the meetings dated in [now]'s month.
({int total, int completed, int cancelled, int noShow, String busiest})
    monthReport(List<Appointment> all, DateTime now) {
  final month = '${now.year}-${now.month.toString().padLeft(2, '0')}';
  final items = all.where((a) => a.date.startsWith(month)).toList();
  int count(AppointmentStatus s) => items.where((a) => a.status == s).length;
  final perFaculty = <String, int>{};
  for (final a in items) {
    perFaculty[a.facultyName] = (perFaculty[a.facultyName] ?? 0) + 1;
  }
  var busiest = '—';
  var most = 0;
  perFaculty.forEach((name, n) {
    if (n > most) {
      busiest = name;
      most = n;
    }
  });
  return (
    total: items.length,
    completed: count(AppointmentStatus.completed),
    cancelled: count(AppointmentStatus.cancelled),
    noShow: count(AppointmentStatus.noShow),
    busiest: busiest,
  );
}

class MonthReportCard extends StatelessWidget {
  const MonthReportCard({super.key, required this.appointments});
  final List<Appointment> appointments;

  @override
  Widget build(BuildContext context) {
    final r = monthReport(appointments, DateTime.now());
    return Card(
      child: ListTile(
        leading: const Icon(Icons.summarize_outlined),
        title: const Text('This month'),
        subtitle: Text('${r.total} meetings · ${r.completed} completed · '
            '${r.cancelled} cancelled · ${r.noShow} no-show\n'
            'Busiest faculty: ${r.busiest}'),
      ),
    );
  }
}
