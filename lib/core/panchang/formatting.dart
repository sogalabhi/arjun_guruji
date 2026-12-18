import 'dates.dart';

/// Panchanga time notation of the website's `panchangFormatting.js`.
///
/// With [extended] the hour keeps counting past midnight (30:29:03 is
/// 06:29:03 the next morning); the next-day label is kept either way.
String panchangTime(num? ms, String dateKey, {bool extended = true, String language = 'kn'}) {
  if (ms == null || !ms.isFinite) return '—';
  final start = dateMillis(dateKey);
  if (start == null) return '—';
  final seconds = ((ms - start) / 1000).floor();
  final offset = (seconds / (msPerDay / 1000)).floor();
  final clock = DateTime.fromMillisecondsSinceEpoch(ms.floor() + istMs, isUtc: true);
  final hours = extended && offset >= 0 ? seconds ~/ 3600 : clock.hour;
  String two(int v) => v.toString().padLeft(2, '0');
  final value = '${two(hours)}:${two(clock.minute)}:${two(clock.second)}';
  final kn = language == 'kn';
  final suffix = offset == 0
      ? ''
      : offset == 1
          ? (kn ? 'ಮರುದಿನ' : 'next day')
          : offset == -1
              ? (kn ? 'ಹಿಂದಿನ ದಿನ' : 'previous day')
              : (kn ? '${offset > 0 ? '+' : ''}$offset ದಿನ' : '${offset > 0 ? '+' : ''}$offset days');
  return suffix.isEmpty ? value : '$value ($suffix)';
}

String panchangDuration(num? ms, {String language = 'kn'}) {
  if (ms == null || !ms.isFinite || ms < 0) return '—';
  final total = (ms / 1000).round();
  final units = language == 'kn' ? ['ಗಂ', 'ನಿ', 'ಸೆ'] : ['h', 'm', 's'];
  return '${total ~/ 3600} ${units[0]} ${(total ~/ 60) % 60} ${units[1]} ${total % 60} ${units[2]}';
}
