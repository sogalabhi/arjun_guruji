import 'package:arjun_guruji/features/Lyrics/domain/entity/lyrics.dart';
import 'package:dartz/dartz.dart';

abstract class LyricsRepository {
  Future<Either<String, List<Lyrics>>> fetchAllLyrics();

  /// What was saved on this phone by the last load; empty if nothing yet.
  List<Lyrics> getCachedLyrics();
}
