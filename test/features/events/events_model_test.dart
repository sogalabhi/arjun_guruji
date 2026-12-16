import 'package:hive/src/binary/binary_reader_impl.dart';
import 'package:hive/src/binary/binary_writer_impl.dart';
import 'package:arjun_guruji/features/EventManagement/data/model/events_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  final start = Timestamp.fromDate(DateTime.utc(2026, 10, 11, 3, 30));

  test('maps the new series, imageUrl and mapUrl fields', () {
    final model = EventModel.tryFromFirestore('a', {
      'title': ' Sri Mahaganapati Homa ',
      'startDate': start,
      'endDate': start,
      'series': ' Navaratri 2026 ',
      'imageUrl': 'https://example.org/a.jpg',
      'mapUrl': 'https://maps.app.goo.gl/x',
    })!;
    expect(model.title, 'Sri Mahaganapati Homa');
    expect(EventModel.toEntity(model).series, 'Navaratri 2026');
    expect(EventModel.toEntity(model).imageUrl, 'https://example.org/a.jpg');
    expect(EventModel.toEntity(model).mapUrl, 'https://maps.app.goo.gl/x');
  });

  test('series defaults to empty', () {
    final model = EventModel.tryFromFirestore('a', {'title': 'x', 'startDate': start})!;
    expect(model.series, '');
    expect(EventModel.toEntity(model).series, '');
    expect(model.endDate, model.startDate, reason: 'missing end date falls back to the start');
  });

  test('a missing or unreadable start date drops the record instead of throwing', () {
    expect(EventModel.tryFromFirestore('a', {'title': 'x'}), isNull);
    expect(EventModel.tryFromFirestore('a', {'title': 'x', 'startDate': 'invalid'}), isNull);
    expect(EventModel.tryFromFirestore('a', {'title': 'x', 'startDate': 5}), isNull);
  });

  test('odd field types do not throw', () {
    final model = EventModel.tryFromFirestore('a', {
      'title': 'x',
      'startDate': start,
      'galleryLinks': ['https://example.org/a.jpg', null, 4],
      'activities': [null, {'time': '6 PM', 'activity': 'Arati'}],
      'venue': 5,
    })!;
    expect(model.galleryLinks, ['https://example.org/a.jpg']);
    expect(model.venue, '');
    expect(model.activities, hasLength(1));
  });

  test('an event cached before the redesign still loads, with null new fields', () {
    // Bytes exactly as the old adapter wrote them: 19 fields, indices 0-16, 19, 20.
    final registry = Hive as TypeRegistry;
    final writer = BinaryWriterImpl(registry);
    final m = EventModel.tryFromFirestore('a', {'title': 'x', 'startDate': start, 'endDate': start})!;
    writer
      ..writeByte(19)
      ..writeByte(0)..write(m.id)
      ..writeByte(1)..write(m.title)
      ..writeByte(2)..write(m.eventType)
      ..writeByte(3)..write(m.startDate)
      ..writeByte(4)..write(m.endDate)
      ..writeByte(5)..write(m.venue)
      ..writeByte(6)..write(m.city)
      ..writeByte(7)..write(m.place)
      ..writeByte(8)..write(m.guest)
      ..writeByte(9)..write(m.frequency)
      ..writeByte(10)..write(m.day)
      ..writeByte(11)..write(m.activities)
      ..writeByte(12)..write(m.description)
      ..writeByte(13)..write(m.interestedCount)
      ..writeByte(14)..write(m.galleryLinks)
      ..writeByte(15)..write(m.status)
      ..writeByte(16)..write(m.isFeatured)
      ..writeByte(19)..write(m.tags)
      ..writeByte(20)..write(m.lastUpdated);
    final old = EventModelAdapter().read(BinaryReaderImpl(writer.toBytes(), registry));
    expect(old.title, 'x');
    expect(old.series, isNull);
    expect(old.imageUrl, isNull);
    expect(EventModel.toEntity(old).series, '');
  });

  test('the slug field round-trips through Firestore mapping and the Hive cache', () {
    final model = EventModel.tryFromFirestore('recurringEvent1', {
      'title': 'ಗುರುವಾರದ ಭಜನೆ', 'startDate': start, 'slug': ' sai-baba-arti ',
    })!;
    expect(EventModel.toEntity(model).linkName, 'sai-baba-arti');
    expect(EventModel.fromFirestore('b', {'title': 'x', 'startDate': start, 'endDate': start}).slug, '');

    final registry = Hive as TypeRegistry;
    final writer = BinaryWriterImpl(registry);
    EventModelAdapter().write(writer, model);
    final back = EventModelAdapter().read(BinaryReaderImpl(writer.toBytes(), registry));
    expect(back.slug, 'sai-baba-arti');
    expect(back.mapUrl, model.mapUrl);
    expect(EventModel.toEntity(back).linkName, 'sai-baba-arti');
  });
}
