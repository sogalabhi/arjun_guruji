import 'package:arjun_guruji/core/panchang/cities.dart';
import 'package:arjun_guruji/core/widgets/brand_colors.dart';
import 'package:flutter/material.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

/// A bottom sheet with a search box over the 69 Panchang cities. Returns the
/// chosen city, or null when it is closed without choosing.
Future<String?> showCityPicker(BuildContext context, String current) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _CitySheet(current: current),
  );
}

class _CitySheet extends StatefulWidget {
  final String current;
  const _CitySheet({required this.current});

  @override
  State<_CitySheet> createState() => _CitySheetState();
}

class _CitySheetState extends State<_CitySheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final matches = [
      for (final c in panchangCities)
        if (q.isEmpty || c.toLowerCase().contains(q) || normalizeCity(q) == c) c,
    ];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (_, controller) => Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 12),
          Text(context.tr('panchang.chooseCity'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              autofocus: false,
              style: const TextStyle(fontSize: 17),
              decoration: InputDecoration(
                labelText: context.tr('panchang.searchCity'),
                hintText: context.tr('panchang.cityPlaceholder'),
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: matches.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(context.tr('panchang.noCities'), style: const TextStyle(fontSize: 17)),
                  )
                : ListView.builder(
                    controller: controller,
                    itemCount: matches.length,
                    itemBuilder: (_, i) {
                      final city = matches[i];
                      final selected = city == widget.current;
                      return ListTile(
                        minVerticalPadding: 12,
                        leading: Icon(Icons.location_on_outlined, color: selected ? Brand.royal : Colors.grey),
                        title: Text(city, style: TextStyle(fontSize: 17, fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
                        trailing: selected ? Icon(Icons.check, color: Brand.royal, semanticLabel: context.tr('panchang.selected')) : null,
                        onTap: () => Navigator.pop(context, city),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
