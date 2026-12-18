import 'package:arjun_guruji/core/notifications/push_permission.dart';
import 'package:arjun_guruji/core/widgets/brand_colors.dart';
import 'package:flutter/material.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

/// The short explanation shown before the system permission dialog.
/// Pops `true` for Allow and `false` for Not now.
class PushPermissionPrompt extends StatelessWidget {
  const PushPermissionPrompt({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.notifications_active, size: 40, color: Brand.royal),
      title: Text(
        context.tr('push.title'),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Brand.navy),
      ),
      content: Text(
        context.tr('push.text'),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 16, height: 1.45),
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
          child: Text(context.tr('push.notNow')),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(Icons.check),
          label: Text(context.tr('common.allow')),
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
  final tr = LanguageScope.read(context);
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
      content: Text(
        tr('push.off'),
        style: const TextStyle(fontSize: 16),
      ),
      action: SnackBarAction(label: tr('settings.openSettings'), onPressed: permissions.openSettings),
    ));
  }
}
