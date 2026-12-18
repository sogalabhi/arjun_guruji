import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/core/widgets/gradient_background.dart';
import 'package:arjun_guruji/features/Contact/data/contact_info.dart';
import 'package:arjun_guruji/features/Contact/presentation/pages/donate_page.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

/// The one Contact page (the website's /contact): tap to call, WhatsApp or get
/// directions, the trust's two addresses, the bus to the Ashrama, and the
/// trust online. The Donate page is reached from here too.
class ContactPage extends StatelessWidget {
  /// Opens a link (web page, phone, mail). The phone's own unless given (tests do).
  final Future<bool> Function(Uri url)? openUrl;

  const ContactPage({super.key, this.openUrl});

  static const _card = Color(0x14FFFFFF);
  static const _cardEdge = Color(0x1EFFFFFF);

  Future<void> _open(BuildContext context, String url) async {
    var opened = false;
    try {
      opened = await (openUrl ?? _launch)(Uri.parse(url));
    } catch (_) {
      // Told below, like any other link that would not open.
    }
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context.tr('contact.linkError'), style: const TextStyle(fontSize: 16)),
      ));
    }
  }

  static Future<bool> _launch(Uri url) {
    final web = url.scheme == 'http' || url.scheme == 'https';
    return launchUrl(url, mode: web ? LaunchMode.externalApplication : LaunchMode.platformDefault);
  }

  @override
  Widget build(BuildContext context) {
    final where = ContactInfo.locations;
    return Scaffold(
      appBar: GradientAppBar(title: context.tr('nav.contact'), showBackButton: true),
      body: GradientBackground(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipOval(
                    child: Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(4),
                      child: Image.asset('assets/snsdslogo.png', width: 72, height: 72, fit: BoxFit.contain),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('SNSDS Trust',
                            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(context.tr('contact.stay'),
                            style: const TextStyle(color: Colors.white70, fontSize: 16)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _heading(context.tr('contact.tap')),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(context.tr('contact.tapSub'),
                    style: const TextStyle(color: Colors.white70, fontSize: 16)),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _action(context, Icons.phone, context.tr('contact.callShort'), ContactInfo.phone, ContactInfo.phoneUrl),
                  _action(context, Icons.chat, context.tr('contact.whatsappShort'), context.tr('contact.channel'), ContactInfo.whatsapp),
                  _action(context, Icons.directions, context.tr('contact.directionsShort'), _placeTitle(context, where.first), where.first.mapUrl),
                ],
              ),
              const SizedBox(height: 28),
              _heading(context.tr('contact.visit')),
              const SizedBox(height: 12),
              for (final place in where) _placeCard(context, place),
              _busCard(context),
              const SizedBox(height: 16),
              _heading(context.tr('contact.online')),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _cardEdge),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final link in ContactInfo.social)
                      _row(context, icon: link.icon, title: link.id == 'website' ? context.tr('contact.social.website') : link.title, url: link.url, external: true),
                    _row(context,
                        icon: Icons.mail_outline,
                        title: context.tr('contact.email'),
                        subtitle: ContactInfo.email,
                        url: ContactInfo.emailUrl),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: _card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _cardEdge),
                ),
                clipBehavior: Clip.antiAlias,
                child: _row(context,
                    icon: Icons.volunteer_activism,
                    title: context.tr('contact.donate'),
                    onTap: () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => const DonatePage()))),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The place's name in the app language (the data holds the English one).
  String _placeTitle(BuildContext context, ContactPlace place) => context.tr('contact.loc.${place.id}');

  String _placeAddress(BuildContext context, ContactPlace place) =>
      place.id == 'ashrama' ? context.tr('contact.loc.ashramaAddress') : place.address;

  Widget _heading(String text) => Text(text,
      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold));

  /// One of the three big buttons: a round icon with its label under it.
  Widget _action(BuildContext context, IconData icon, String label, String detail, String url) {
    return Expanded(
      child: Semantics(
        button: true,
        label: '$label $detail',
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _open(context, url),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: Icon(icon, color: const Color(0xFF010036), size: 30),
                  ),
                  const SizedBox(height: 8),
                  Text(label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                  Text(detail,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _placeCard(BuildContext context, ContactPlace place) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(place.icon, color: Colors.amber, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Text(_placeTitle(context, place),
                    style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(_placeAddress(context, place),
              style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.4)),
          if (place.directions != null) ...[
            const SizedBox(height: 12),
            Text(place.directions!,
                style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.4)),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _open(context, place.mapUrl),
              icon: const Icon(Icons.map_outlined, size: 20, color: Colors.black),
              label: Text(context.tr('contact.openMaps'),
                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _busCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _cardEdge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.directions_bus_outlined, color: Colors.amber, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Text(context.tr('contact.bus'),
                    style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(ContactInfo.bus, style: TextStyle(color: Colors.white70, fontSize: 16, height: 1.4)),
        ],
      ),
    );
  }

  /// A full-width tappable row of the Online card.
  Widget _row(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    String? url,
    bool external = false,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap ?? () => _open(context, url!),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Icon(icon, color: Colors.amber, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: Colors.white, fontSize: 17)),
                    if (subtitle != null)
                      Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 15)),
                  ],
                ),
              ),
              Icon(external ? Icons.open_in_new : Icons.chevron_right, color: Colors.white54, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
