import 'package:arjun_guruji/core/widgets/brand_colors.dart';
import 'package:flutter/material.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

/// The app bar bell with a yellow badge showing how many announcements are
/// new. No badge when there are none.
class NotificationBell extends StatelessWidget {
  final int count;
  final VoidCallback onPressed;

  const NotificationBell({super.key, required this.count, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final label = count > 0
        ? context.tr('home.announcementsNew', {'n': count})
        : context.tr('home.announcements');
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: SizedBox(
        width: 56,
        height: 56,
        child: Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              tooltip: label,
              iconSize: 28,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(count > 0 ? Icons.notifications_active : Icons.notifications),
              onPressed: onPressed,
            ),
            if (count > 0)
              Positioned(
                top: 2,
                right: 0,
                child: IgnorePointer(
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Brand.yellow,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: Brand.navy, width: 1.5),
                    ),
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      style: const TextStyle(
                        color: Brand.navy,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
