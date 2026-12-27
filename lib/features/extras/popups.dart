import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/presentation/providers/auth_providers.dart';
import '../notifications/domain/entities/app_notification.dart';
import '../notifications/presentation/providers/notifications_providers.dart';
import 'popup_io.dart' if (dart.library.js_interop) 'popup_web.dart';

/// Unread alerts that were not there before. Nothing on the first load.
List<AppNotification> newAlerts(
        Set<String>? seen, List<AppNotification> now) =>
    seen == null
        ? const []
        : [
            for (final n in now)
              if (!n.isRead && !seen.contains(n.id)) n
          ];

/// Pops a system notification when a new alert arrives while the app is open.
class PopupListener extends ConsumerStatefulWidget {
  const PopupListener({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<PopupListener> createState() => _PopupListenerState();
}

class _PopupListenerState extends ConsumerState<PopupListener> {
  String? _uid;
  Set<String>? _seen;

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(authStateProvider).valueOrNull?.uid;
    if (uid != _uid) {
      _uid = uid;
      _seen = null;
    }
    if (uid != null) {
      ref.listen(userNotificationsProvider(uid), (_, next) {
        final list = next.valueOrNull;
        if (list == null) return;
        for (final n in newAlerts(_seen, list)) {
          showPopup(n.id.hashCode & 0x7fffffff, n.title, n.body)
              .catchError((Object _) {});
        }
        _seen = {...?_seen, for (final n in list) n.id};
      });
    }
    return widget.child;
  }
}

/// Browsers only ask for permission after a tap, hence this button.
class EnablePopupsButton extends StatelessWidget {
  const EnablePopupsButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Turn on pop-up notifications',
      icon: const Icon(Icons.notifications_active_outlined),
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        var on = false;
        try {
          on = await askPopupPermission();
          if (on) {
            await showPopup(1, 'Notifications are on',
                'New alerts will pop up while the app is open.');
          }
        } catch (_) {}
        messenger.showSnackBar(SnackBar(
            content: Text(on
                ? 'Pop-up notifications are on.'
                : 'Notifications are blocked. Allow them in your browser or phone settings.')));
      },
    );
  }
}
