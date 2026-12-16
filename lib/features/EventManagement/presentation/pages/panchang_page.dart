import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/core/widgets/gradient_background.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/event_format.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/panchang_service.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/widgets/event_widgets.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/widgets/panchang_card.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_event.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The Panchang for one day, with the city picker. Opened from "Panchang for
/// this day" on the Events calendar. [date] is a calendar date (its year,
/// month and day are what count).
class PanchangPage extends StatelessWidget {
  final DateTime date;
  const PanchangPage({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const GradientAppBar(title: 'Panchang'),
      body: GradientBackground(
        child: BlocBuilder<SettingsBloc, SettingsState>(
          builder: (context, settingsState) {
            final cityName = settingsState.settings.panchangCity;
            final info = PanchangService.getForDate(date, cityName);
            final ms = DateTime.utc(date.year, date.month, date.day)
                .millisecondsSinceEpoch;
            return EventsColumn(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(0, 16, 0, 32),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      formatDateLong(ms),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  PanchangCard(
                    info: info,
                    cityName: cityName,
                    availableCities: PanchangService.supportedCities,
                    onCityChanged: (city) =>
                        context.read<SettingsBloc>().add(UpdatePanchangCity(city)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
