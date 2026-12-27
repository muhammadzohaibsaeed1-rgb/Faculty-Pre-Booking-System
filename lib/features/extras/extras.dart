import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/route_names.dart';
import '../../core/utils/time_utils.dart';
import '../appointments/domain/entities/appointment.dart';
import '../appointments/presentation/providers/slot_providers.dart';
import '../auth/presentation/providers/auth_providers.dart';
import '../users/presentation/providers/users_providers.dart';

/// Approved meetings that start within the next 24 hours.
List<Appointment> dueSoon(List<Appointment> all, DateTime now) {
  return all.where((a) {
    if (a.status != AppointmentStatus.approved) return false;
    final start = combine(parseDateKey(a.date), parseHm(a.startTime));
    final wait = start.difference(now);
    return !wait.isNegative && wait.inHours < 24;
  }).toList();
}

class ReminderCard extends StatelessWidget {
  const ReminderCard({super.key, required this.bookings});
  final AsyncValue<List<Appointment>> bookings;

  @override
  Widget build(BuildContext context) {
    final due = dueSoon(bookings.valueOrNull ?? const [], DateTime.now());
    return Column(children: [
      for (final a in due)
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: ListTile(
            leading: const Icon(Icons.alarm),
            title: Text('Reminder: meeting with ${a.facultyName}'),
            subtitle: Text('${a.date} at ${a.startTime}'),
          ),
        ),
    ]);
  }
}

CollectionReference<Map<String, dynamic>> _waitlist(WidgetRef ref) =>
    ref.read(firestoreProvider).collection('waitlist');

final myWaitlistProvider = StreamProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, uid) {
  return ref
      .watch(firestoreProvider)
      .collection('waitlist')
      .where('studentId', isEqualTo: uid)
      .snapshots()
      .map((s) => s.docs.map((d) => {...d.data(), 'id': d.id}).toList());
});

/// Shown under an empty slot list: wait for that day to open up.
class WaitlistButton extends ConsumerWidget {
  const WaitlistButton(
      {super.key, required this.facultyId, required this.date});
  final String facultyId;
  final String date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider).valueOrNull?.uid;
    if (uid == null) return const SizedBox.shrink();
    final id = '${uid}_${facultyId}_$date';
    final mine = ref.watch(myWaitlistProvider(uid)).valueOrNull ?? const [];
    final joined = mine.any((e) => e['id'] == id);
    final name = ref.watch(userDocProvider(facultyId)).valueOrNull?.name;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: OutlinedButton.icon(
        icon: Icon(joined ? Icons.check : Icons.hourglass_empty),
        label: Text(joined ? 'On the waiting list' : 'Join waiting list'),
        onPressed: joined
            ? null
            : () => _waitlist(ref).doc(id).set({
                  'studentId': uid,
                  'facultyId': facultyId,
                  'facultyName': name ?? 'Faculty',
                  'date': date,
                  'createdAt': FieldValue.serverTimestamp(),
                }),
      ),
    );
  }
}

/// The student's waiting list on the home screen.
class WaitlistCard extends ConsumerWidget {
  const WaitlistCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider).valueOrNull?.uid;
    if (uid == null) return const SizedBox.shrink();
    final today = dateKey(DateTime.now());
    final mine = ref.watch(myWaitlistProvider(uid)).valueOrNull ?? const [];
    return Column(children: [
      for (final e in mine)
        if ((e['date'] as String).compareTo(today) >= 0) _WaitlistTile(entry: e),
    ]);
  }
}

class _WaitlistTile extends ConsumerWidget {
  const _WaitlistTile({required this.entry});
  final Map<String, dynamic> entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final facultyId = entry['facultyId'] as String;
    final date = entry['date'] as String;
    final slots = ref.watch(
        freeSlotsProvider((facultyId: facultyId, dateKey: date)));
    final open = slots.valueOrNull?.isNotEmpty == true;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: open ? Theme.of(context).colorScheme.tertiaryContainer : null,
      child: ListTile(
        leading: Icon(open ? Icons.notifications_active : Icons.hourglass_empty),
        title: Text(open ? 'A slot is free now' : 'On the waiting list'),
        subtitle: Text('${entry['facultyName']} · $date'),
        onTap: () => context.push(RouteNames.facultyDetail(facultyId)),
        trailing: IconButton(
          tooltip: 'Leave waiting list',
          icon: const Icon(Icons.close),
          onPressed: () => _waitlist(ref).doc(entry['id'] as String).delete(),
        ),
      ),
    );
  }
}

final facultyRatingsProvider =
    StreamProvider.autoDispose.family<List<int>, String>((ref, facultyId) {
  return ref
      .watch(firestoreProvider)
      .collection('ratings')
      .where('facultyId', isEqualTo: facultyId)
      .snapshots()
      .map((s) => [for (final d in s.docs) d.data()['stars'] as int]);
});

/// "4.5 ★ (2 ratings)" on the faculty profile.
class FacultyRating extends ConsumerWidget {
  const FacultyRating({super.key, required this.facultyId});
  final String facultyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stars =
        ref.watch(facultyRatingsProvider(facultyId)).valueOrNull ?? const [];
    if (stars.isEmpty) return const Text('No ratings yet');
    final avg = stars.reduce((a, b) => a + b) / stars.length;
    final word = stars.length == 1 ? 'rating' : 'ratings';
    return Text('${avg.toStringAsFixed(1)} ★ (${stars.length} $word)',
        style: const TextStyle(fontWeight: FontWeight.w600));
  }
}

final _myRatingProvider =
    StreamProvider.autoDispose.family<int?, String>((ref, appointmentId) {
  return ref
      .watch(firestoreProvider)
      .collection('ratings')
      .doc(appointmentId)
      .snapshots()
      .map((d) => d.data()?['stars'] as int?);
});

/// Star rating for a completed meeting. One rating per meeting.
class RatingCard extends ConsumerWidget {
  const RatingCard({super.key, required this.appointment});
  final Appointment appointment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (appointment.status != AppointmentStatus.completed) {
      return const SizedBox.shrink();
    }
    final rating = ref.watch(_myRatingProvider(appointment.id));
    if (!rating.hasValue) return const SizedBox.shrink();
    final given = rating.value;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          Text(given == null ? 'Rate this meeting' : 'Your rating'),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: '$i of 5',
                icon: Icon(i <= (given ?? 0) ? Icons.star : Icons.star_border,
                    color: Colors.amber.shade700),
                onPressed: given != null
                    ? null
                    : () => ref
                            .read(firestoreProvider)
                            .collection('ratings')
                            .doc(appointment.id)
                            .set({
                          'studentId': appointment.studentId,
                          'facultyId': appointment.facultyId,
                          'stars': i,
                        }),
              ),
          ]),
        ]),
      ),
    );
  }
}
