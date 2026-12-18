import 'package:flutter/material.dart';

/// The trust's published contact details and links. The same text as the
/// website's src/features/contact/contactInfo.js: change them in both places.
class ContactPlace {
  /// Names the translation keys: contact.loc.{id}.
  final String id;
  final String title;
  final String address;

  /// How to get there, in Kannada. Not every place has it.
  final String? directions;
  final String mapUrl;
  final IconData icon;

  const ContactPlace({
    required this.id,
    required this.title,
    required this.address,
    required this.mapUrl,
    required this.icon,
    this.directions,
  });
}

class ContactLink {
  /// Set when the title is translated (contact.social.{id}).
  final String? id;
  final String title;
  final IconData icon;
  final String url;

  const ContactLink({this.id, required this.title, required this.icon, required this.url});
}

class ContactInfo {
  static const phone = '+91 91410 75552';
  static const phoneUrl = 'tel:+919141075552';
  static const email = 'snsdstrustmysore@gmail.com';
  static const emailUrl = 'mailto:$email';
  static const whatsapp = 'https://whatsapp.com/channel/0029VaxAnryLSmbiJv5Elm0T';

  static const locations = [
    ContactPlace(
      id: 'gurunivasa',
      title: 'Gurunivasa',
      address: '#36, "ಗೀತನಿಕೇತನ", ಸೋನಾರ್ ಬೀದಿ, ಚಾಮರಾಜ ಮೊಹಲ್ಲಾ, ಮೈಸೂರು - 570024',
      mapUrl: 'https://maps.app.goo.gl/5yZRd4hzX2zH7MTb8',
      icon: Icons.home_outlined,
    ),
    ContactPlace(
      id: 'ashrama',
      title: 'Shree Venkatarjuna Dhyana Mandira (Ashrama)',
      address:
          'Shree Venkatarjuna Dhyana Mandira, Ranganathapur, Harohalli (J), Karnataka 570028',
      directions:
          'ಶ್ರೀ ವೇಂಕಟಾರ್ಜುನ ಧ್ಯಾನಮಂದಿರ, ಬನ್ನೂರು - ಬಿದರಿಹುಂಡಿ ರಸ್ತೆ, ಹಾರೋಹಳ್ಳಿ ಗ್ರಾಮ, ಮೆಲ್ಲಹಳ್ಳಿ ಗ್ರಾಮದ ಹತ್ತಿರ (ಬನ್ನೂರು ರಸ್ತೆ).',
      mapUrl: 'https://maps.app.goo.gl/j74gF3VznGutsni5A',
      icon: Icons.spa_outlined,
    ),
  ];

  static const bus =
      'ಸಾರಿಗೆ ಸೌಕರ್ಯ ಮಾಹಿತಿ: ಮೈಸೂರು ಬಸ್ ನಿಲ್ದಾಣದಿಂದ ಬನ್ನೂರು ಕಡೆಗೆ ತೆರಳುವ ಬಸ್ ನಂಬರ್: 308, 328, 405. ಇಳಿಯುವ ಸ್ಥಳ: ಬಿದರಹುಂಡಿ ಗೇಟ್.';

  static const social = [
    ContactLink(id: 'website', title: 'Website', icon: Icons.language, url: 'https://sriarjunaavadhoota.org/'),
    ContactLink(
        title: 'YouTube',
        icon: Icons.smart_display,
        url: 'https://youtube.com/@srisriarjunavadhoothamaharaj?si=DakdQ0KQIinug3ac'),
    ContactLink(
        title: 'Facebook',
        icon: Icons.facebook,
        url: 'https://www.facebook.com/share/16dVbzvr8L/'),
    ContactLink(
        title: 'Instagram',
        icon: Icons.camera_alt,
        url:
            'https://www.instagram.com/srisriarjunavadhoothamaharaj?igsh=MTNsNGVyMzNscHVxNg=='),
    ContactLink(
        title: 'Threads',
        icon: Icons.forum,
        url: 'https://www.threads.net/@srisriarjunavadhoothamaharaj'),
  ];
}
