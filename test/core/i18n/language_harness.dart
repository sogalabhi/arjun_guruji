import 'package:arjun_guruji/core/i18n/language_cubit.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';
import 'package:arjun_guruji/core/i18n/tr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';

/// A stand-in for the settings box.
class MemoryBox implements Box {
  final Map<dynamic, dynamic> data = {};

  @override
  dynamic get(dynamic key, {dynamic defaultValue}) =>
      data.containsKey(key) ? data[key] : defaultValue;

  @override
  Future<void> put(dynamic key, dynamic value) async => data[key] = value;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

/// The app's language wiring from lib/main.dart: a cubit above a scope above
/// the app, so a switch rebuilds everything at once.
Widget languageApp(LanguageCubit cubit, Widget home, {List<BlocProvider> providers = const []}) {
  return MultiBlocProvider(
    providers: [BlocProvider<LanguageCubit>.value(value: cubit), ...providers],
    child: BlocBuilder<LanguageCubit, Tr>(
      builder: (context, tr) => LanguageScope(
        tr: tr,
        child: MaterialApp(
          theme: ThemeData(fontFamily: tr.isKannada ? 'notosanskannada' : 'poppins'),
          home: home,
        ),
      ),
    ),
  );
}
