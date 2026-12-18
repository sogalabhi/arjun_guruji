import 'package:arjun_guruji/features/Contact/data/contact_info.dart';
import 'package:arjun_guruji/features/Contact/presentation/pages/contact_page.dart';
import 'package:arjun_guruji/features/Contact/presentation/pages/donate_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> opened;

  setUp(() => opened = []);

  Future<void> pump(
    WidgetTester tester, {
    double textScale = 1,
    Size size = const Size(400, 900),
    bool opens = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: ContactPage(openUrl: (url) async {
        opened.add(url.toString());
        return opens;
      }),
    ));
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    final target = find.text(text);
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pump();
  }

  testWidgets('has what the website contact page has', (tester) async {
    await pump(tester);
    expect(find.text('Contact'), findsOneWidget); // the app bar
    expect(find.text('SNSDS Trust'), findsOneWidget);
    expect(find.text('Tap to contact'), findsOneWidget);
    expect(find.text('+91 91410 75552'), findsOneWidget);
    expect(find.text('Visit us'), findsOneWidget);
    expect(find.text('Gurunivasa'), findsWidgets);
    expect(find.textContaining('ಗೀತನಿಕೇತನ'), findsOneWidget);
    expect(find.text('Shree Venkatarjuna Dhyana Mandira (Ashrama)'), findsOneWidget);
    expect(find.textContaining('Ranganathapur'), findsOneWidget);
    expect(find.textContaining('ಬನ್ನೂರು - ಬಿದರಿಹುಂಡಿ ರಸ್ತೆ'), findsOneWidget);
    expect(find.text('Open in Maps'), findsNWidgets(2));
    expect(find.text('Bus to the Ashrama'), findsOneWidget);
    expect(find.textContaining('308, 328, 405'), findsOneWidget);
    for (final title in ['Website', 'YouTube', 'Facebook', 'Instagram', 'Threads']) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
    await tester.ensureVisible(find.text('Email us'));
    expect(find.text('snsdstrustmysore@gmail.com'), findsOneWidget);
  });

  testWidgets('the three big buttons call, open the WhatsApp channel and give directions',
      (tester) async {
    await pump(tester);
    await tapText(tester, 'Call');
    await tapText(tester, 'WhatsApp');
    await tapText(tester, 'Directions');
    expect(opened, [
      'tel:+919141075552',
      'https://whatsapp.com/channel/0029VaxAnryLSmbiJv5Elm0T',
      'https://maps.app.goo.gl/5yZRd4hzX2zH7MTb8',
    ]);
  });

  testWidgets('each place opens its own map', (tester) async {
    await pump(tester);
    final buttons = find.text('Open in Maps');
    await tester.ensureVisible(buttons.first);
    await tester.tap(buttons.first);
    await tester.ensureVisible(buttons.last);
    await tester.tap(buttons.last);
    expect(opened, [
      'https://maps.app.goo.gl/5yZRd4hzX2zH7MTb8',
      'https://maps.app.goo.gl/j74gF3VznGutsni5A',
    ]);
  });

  testWidgets('social links and email open', (tester) async {
    await pump(tester);
    await tapText(tester, 'Website');
    await tapText(tester, 'Threads');
    await tapText(tester, 'Email us');
    expect(opened, [
      'https://sriarjunaavadhoota.org/',
      'https://www.threads.net/@srisriarjunavadhoothamaharaj',
      'mailto:snsdstrustmysore@gmail.com',
    ]);
  });

  testWidgets('every social link has a web address', (tester) async {
    expect(ContactInfo.social.length, 5);
    for (final link in ContactInfo.social) {
      expect(Uri.parse(link.url).scheme, 'https', reason: link.title);
    }
  });

  testWidgets('a link that will not open says so', (tester) async {
    await pump(tester, opens: false);
    await tapText(tester, 'Call');
    expect(find.text('Could not open that link.'), findsOneWidget);
  });

  testWidgets('Donate is one tap away', (tester) async {
    await pump(tester);
    await tapText(tester, 'Donate');
    await tester.pumpAndSettle();
    expect(find.byType(DonatePage), findsOneWidget);
  });

  for (final scale in [1.0, 1.6, 2.0]) {
    testWidgets('does not overflow at text scale $scale on a small phone', (tester) async {
      await pump(tester, textScale: scale, size: const Size(320, 640));
      await tester.pump();
      expect(tester.takeException(), isNull);
      final scroll = find.byType(SingleChildScrollView);
      await tester.drag(scroll, const Offset(0, -3000));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
