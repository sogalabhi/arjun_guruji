import 'dart:async';

import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/core/widgets/gradient_background.dart';
import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/bloc/event_bloc.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/widgets/event_widgets.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/widgets/events_view.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

/// What the Home "Events" tile opens: programmes as a List or a Calendar,
/// from one fetch.
class EventsPage extends StatelessWidget {
  const EventsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<EventBloc>()..add(FetchEvents()),
      child: const _EventsPageBody(),
    );
  }
}

class _EventsPageBody extends StatefulWidget {
  const _EventsPageBody();

  @override
  State<_EventsPageBody> createState() => _EventsPageBodyState();
}

class _EventsPageBodyState extends State<_EventsPageBody> {
  List<EventEntity>? _events;
  String? _error;
  DateTime _now = DateTime.now();
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    // Keep "Today" and "Happening now" right while the screen stays open.
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      final now = DateTime.now();
      if (mounted && now.minute != _now.minute) setState(() => _now = now);
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  void _retry() {
    setState(() => _error = null);
    context.read<EventBloc>().add(FetchEvents());
  }

  Future<void> _refresh() async {
    final bloc = context.read<EventBloc>();
    bloc.add(FetchEvents());
    await bloc.stream
        .firstWhere((s) => s is EventsLoaded || s is EventsError)
        .timeout(const Duration(seconds: 10), onTimeout: () => EventsLoading());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: GradientAppBar(title: context.tr('nav.events')),
      body: GradientBackground(
        child: BlocListener<EventBloc, EventState>(
          listener: (context, state) {
            if (state is EventsLoaded) {
              setState(() {
                _events = state.events;
                _error = null;
                _now = DateTime.now();
              });
            } else if (state is EventsError) {
              if (_events != null) {
                // Keep showing what we have; just say the refresh failed.
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(context.tr('events.refreshFailed')),
                ));
              } else {
                setState(() => _error = state.message);
              }
            }
          },
          child: _content(),
        ),
      ),
    );
  }

  Widget _content() {
    final events = _events;
    if (events != null) {
      return EventsView(events: events, now: _now, onRefresh: _refresh);
    }
    return EventsColumn(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          if (_error != null)
            EventsErrorState(onRetry: _retry)
          else
            const EventsSkeleton(),
        ],
      ),
    );
  }
}
