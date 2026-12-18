import 'package:arjun_guruji/core/i18n/language_cubit.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The small Home bar button that shows the OTHER language's name ("ಕನ್ನಡ" while
/// the app is in English, "English" while it is in Kannada) and switches to it.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final toKannada = !tr.isKannada;
    final name = tr(toKannada ? 'lang.name.kn' : 'lang.name.en');
    return Semantics(
      button: true,
      label: tr('lang.switchTo', {'name': name}),
      excludeSemantics: true,
      child: Center(
        child: TextButton(
          onPressed: () => context.read<LanguageCubit>().toggle(),
          style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            name,
            maxLines: 1,
            style: TextStyle(
              fontFamily: toKannada ? 'notosanskannada' : null,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
