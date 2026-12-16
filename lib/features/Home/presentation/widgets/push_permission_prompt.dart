import 'package:arjun_guruji/core/notifications/push_permission.dart';
import 'package:arjun_guruji/core/widgets/brand_colors.dart';
import 'package:flutter/material.dart';

/// The short explanation shown before the system permission dialog.
/// Pops `true` for Allow and `false` for Not now.
class PushPermissionPrompt extends StatelessWidget {
  const PushPermissionPrompt({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.notifications_active, size: 40, color: Brand.royal),
      title: const Text(
        'Get notified about programmes and announcements',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Brand.navy),
      ),
      content: const Text(
        'We will send a short notice when there is a new programme or announcement. '
        'You can turn this off any time in Settings.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 16, height: 1.45),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      actionsOverflowButtonSpacing: 8,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(
            minimumSize: const Size(120, 48),
            textStyle: const TextStyle(fontSize: 18),
          ),
          child: const Text('Not now'),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(Icons.check),
          label: const Text('Allow'),
          style: FilledButton.styleFrom(
            backgroundColor: Brand.royal,
            minimumSize: const Size(120, 48),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

/// Shows the explanation, then the system dialog if the user says Allow.
/// "Not now" is remembered for [promptSnooze].
Future<void> showPushPermissionPrompt(
  BuildContext context,
  PushPermissionService permissions,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final allow = await showDialog<bool>(
    context: context,
    builder: (_) => const PushPermissionPrompt(),
  );
  if (allow != true) {
    await permissions.snooze();
    return;
  }
  final result = await permissions.request();
  if (result != PushPermission.granted) {
    messenger?.showSnackBar(SnackBar(
      duration: const Duration(seconds: 8),
      content: const Text(
        'Notifications are off. You can turn them on in your phone settings.',
        style: TextStyle(fontSize: 16),
      ),
      action: SnackBarAction(label: 'Open settings', onPressed: permissions.openSettings),
    ));
  }
}
