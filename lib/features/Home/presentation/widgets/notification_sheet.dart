import 'package:arjun_guruji/core/motion/motion.dart';
import 'package:arjun_guruji/core/widgets/brand_colors.dart';
import 'package:arjun_guruji/features/Notifications/domain/notification.dart';
import 'package:flutter/material.dart';

/// The latest announcement as a bottom sheet over Home: photo, title,
/// description, then View and Close. [onView] runs after the sheet closes.
Future<void> showNotificationSheet(
  BuildContext context,
  NotificationEntity notification, {
  required VoidCallback onView,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    sheetAnimationStyle: AnimationStyle(
      duration: Motion.duration(context, Motion.standard),
      reverseDuration: Motion.duration(context, Motion.quick),
    ),
    builder: (sheetContext) => NotificationSheet(
      notification: notification,
      onView: () {
        Navigator.of(sheetContext).pop();
        onView();
      },
      onClose: () => Navigator.of(sheetContext).pop(),
    ),
  );
}

class NotificationSheet extends StatelessWidget {
  final NotificationEntity notification;
  final VoidCallback onView;
  final VoidCallback onClose;

  const NotificationSheet({
    super.key,
    required this.notification,
    required this.onView,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final image = notification.image;
    return Container(
      decoration: const BoxDecoration(
        gradient: Brand.gradient,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.white38,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: const [
                      Icon(Icons.campaign, color: Brand.yellow, size: 22),
                      SizedBox(width: 8),
                      Text(
                        'New announcement',
                        style: TextStyle(
                          color: Brand.yellow,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  if (image != null) ...[
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 200),
                        child: Image.network(
                          image,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Semantics(
                    header: true,
                    child: Text(
                      notification.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                  ),
                  if (notification.description.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      notification.description,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        height: 1.45,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onClose,
                          icon: const Icon(Icons.close),
                          label: const Text('Close'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white70, width: 1.5),
                            minimumSize: const Size(0, 52),
                            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: onView,
                          icon: const Icon(Icons.arrow_forward),
                          label: const Text('View'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Brand.yellow,
                            foregroundColor: Brand.navy,
                            minimumSize: const Size(0, 52),
                            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
