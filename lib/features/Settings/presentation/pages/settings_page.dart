import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/notifications/push_permission.dart';
import '../../../../core/reader/reading_palette.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../../../core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/core/i18n/language_cubit.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';
import 'package:arjun_guruji/core/panchang/cities.dart';
import '../bloc/settings_bloc.dart';
import '../bloc/settings_event.dart';
import '../bloc/settings_state.dart';
import 'package:arjun_guruji/injection_container.dart';

/// The website's privacy page (its /privacy route).
final Uri privacyPolicyUrl = Uri.parse('https://arjunguruji.vercel.app/privacy');

class SettingsPage extends StatefulWidget {
  /// Notification permission. The app's own unless given (tests do).
  final PushPermissionService? permissions;

  /// Opens a web page in the browser. The phone's own unless given (tests do).
  final Future<bool> Function(Uri url)? openUrl;

  const SettingsPage({super.key, this.permissions, this.openUrl});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> with WidgetsBindingObserver {
  String _version = '';

  /// What the phone says about notifications; null until known.
  PushPermission? _permission;

  PushPermissionService get _permissions => widget.permissions ?? sl<PushPermissionService>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadPackageInfo();
    _loadPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Back from the phone's settings: show what is true now.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadPermission();
  }

  Future<void> _loadPermission() async {
    try {
      final status = await _permissions.status();
      if (mounted) setState(() => _permission = status);
    } catch (_) {
      // Unknown: the switch then just shows the saved choice.
    }
  }

  /// Turning on needs the phone's permission. Turning off never does.
  Future<void> _onToggle(bool value) async {
    final bloc = context.read<SettingsBloc>();
    if (!value) {
      bloc.add(ToggleNotifications(false));
      return;
    }
    var status = _permission ?? await _permissions.status();
    if (status != PushPermission.granted && await _permissions.canAskSystem()) {
      status = await _permissions.request();
    }
    if (!mounted) return;
    setState(() => _permission = status);
    if (status == PushPermission.granted) {
      bloc.add(ToggleNotifications(true));
    } else {
      _showBlockedNote();
    }
  }

  void _showBlockedNote() {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      duration: const Duration(seconds: 8),
      content: Text(
        context.tr('settings.blockedNote'),
        style: const TextStyle(fontSize: 16),
      ),
      action: SnackBarAction(label: context.tr('settings.openSettings'), onPressed: _permissions.openSettings),
    ));
  }

  Future<void> _openPrivacyPolicy() async {
    var opened = false;
    try {
      opened = await (widget.openUrl ?? _openInBrowser)(privacyPolicyUrl);
    } catch (_) {
      // Told below, like any other page that would not open.
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context.tr('settings.privacyError'), style: const TextStyle(fontSize: 16)),
      ));
    }
  }

  static Future<bool> _openInBrowser(Uri url) =>
      launchUrl(url, mode: LaunchMode.externalApplication);

  Future<void> _loadPackageInfo() async {
    final info = await PackageInfo.fromPlatform();
    setState(() {
      _version = 'v${info.version} (${info.buildNumber})';
    });
  }

  bool get _blocked => _permission == PushPermission.denied;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: GradientAppBar(title: context.tr('nav.settings')),
      body: GradientBackground(
        child: BlocBuilder<SettingsBloc, SettingsState>(
          builder: (context, state) {
            final settings = state.settings;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildSectionHeader(context.tr('lang.setting')),
                _buildCard(child: const _LanguageChoice()),
                const SizedBox(height: 24),
                _buildSectionHeader(context.tr('settings.appearance')),
                _buildCard(
                  child: Column(
                    children: [
                      ListTile(
                        title: Text(context.tr('settings.readingTheme')),
                        subtitle: Text(
                          context.tr('settings.theme.${settings.readingTheme}').toUpperCase(),
                          style: TextStyle(color: Colors.amber[700]),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _themeButton(context, 'light', Icons.light_mode, settings.readingTheme),
                            const SizedBox(width: 8),
                            _themeButton(context, 'sepia', Icons.menu_book, settings.readingTheme),
                            const SizedBox(width: 8),
                            _themeButton(context, 'dark', Icons.dark_mode, settings.readingTheme),
                          ],
                        ),
                      ),
                      const Divider(),
                      _fontStyleRow(context, settings.fontStyle),
                      const Divider(),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(child: Text(context.tr('settings.textSize'), style: const TextStyle(fontSize: 16))),
                                Text('${settings.fontSize.toInt()}', style: TextStyle(color: Colors.amber[700], fontWeight: FontWeight.bold)),
                              ],
                            ),
                            Slider(
                              min: 16,
                              max: 32,
                              value: settings.fontSize,
                              activeColor: Colors.amber[700],
                              thumbColor: Colors.amber[700],
                              onChanged: (value) {
                                context.read<SettingsBloc>().add(UpdateFontSize(value));
                              },
                            ),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: ReadingPalette.of(settings.readingTheme).background,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: Text(
                                'ಶ್ರೀ ಗುರುಭ್ಯೋ ನಮಃ\n${context.tr('settings.preview')}',
                                style: TextStyle(
                                  fontSize: settings.fontSize,
                                  fontFamily: settings.fontStyle == 'serif' 
                                      ? 'notoserifkannada' 
                                      : 'notosanskannada',
                                  height: 1.5,
                                  color: ReadingPalette.of(settings.readingTheme).ink,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                _buildSectionHeader(context.tr('settings.notifications')),
                _buildCard(
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: Text(context.tr('settings.push'), style: const TextStyle(fontSize: 16)),
                        subtitle: Text(
                          _blocked
                              ? context.tr('settings.pushBlocked')
                              : context.tr('settings.pushOn'),
                          style: const TextStyle(fontSize: 14),
                        ),
                        // Honest: on only when the phone allows it too.
                        value: settings.enableNotifications && !_blocked,
                        activeColor: Colors.amber[700],
                        onChanged: _onToggle,
                      ),
                      if (_blocked)
                        ListTile(
                          leading: const Icon(Icons.settings, color: Colors.blue),
                          title: Text(context.tr('settings.openPhone'), style: const TextStyle(fontSize: 16)),
                          subtitle: Text(
                            context.tr('settings.openPhoneNote'),
                            style: const TextStyle(fontSize: 14),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: _permissions.openSettings,
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                _buildSectionHeader(context.tr('nav.panchang')),
                _buildCard(
                  child: ListTile(
                    leading: const Icon(Icons.location_city, color: Colors.deepOrange),
                    title: Text(context.tr('settings.panchangCity')),
                    subtitle: Text(settings.panchangCity, style: TextStyle(color: Colors.amber[700])),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showCityPicker(context, settings.panchangCity),
                  ),
                ),

                const SizedBox(height: 24),
                _buildSectionHeader(context.tr('settings.about')),
                _buildCard(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.share, color: Colors.blue),
                        title: Text(context.tr('settings.shareApp')),
                        onTap: () {
                          Share.share(context.tr('settings.shareText', {
                            'url': 'https://play.google.com/store/apps/details?id=org.snsds.arjunguruji',
                          }));
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.privacy_tip_outlined, color: Colors.teal),
                        title: Text(context.tr('settings.privacy')),
                        trailing: const Icon(Icons.open_in_new, size: 20),
                        onTap: _openPrivacyPolicy,
                      ),
                      ListTile(
                        leading: const Icon(Icons.info, color: Colors.grey),
                        title: Text(context.tr('settings.version')),
                        trailing: Text(_version, style: const TextStyle(color: Colors.grey)),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                ElevatedButton.icon(
                  icon: const Icon(Icons.restore),
                  label: Text(context.tr('settings.reset')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red[50],
                    foregroundColor: Colors.red,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(context.tr('settings.resetTitle')),
                        content: Text(context.tr('settings.resetText')),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(context.tr('common.cancel')),
                          ),
                          TextButton(
                            onPressed: () {
                              context.read<SettingsBloc>().add(ResetSettings());
                              Navigator.pop(context);
                            },
                            child: Text(context.tr('settings.resetButton'), style: const TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 40),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: child,
    );
  }

  /// Modern / Classic. Beside the title normally; under it when the phone's own
  /// text size is large, where the two would not fit on one line.
  Widget _fontStyleRow(BuildContext context, String fontStyle) {
    final picker = SegmentedButton<String>(
      segments: [
        ButtonSegment(value: 'sans-serif', label: Text(context.tr('settings.font.modern'))),
        ButtonSegment(value: 'serif', label: Text(context.tr('settings.font.classic'))),
      ],
      selected: {fontStyle},
      onSelectionChanged: (Set<String> newSelection) {
        context.read<SettingsBloc>().add(UpdateFontStyle(newSelection.first));
      },
    );
    final large = MediaQuery.textScalerOf(context).scale(16) > 16 * 1.3;
    // Kannada names are longer too, so they also get the stacked layout.
    if (!large && !context.tr.isKannada) {
      return ListTile(title: Text(context.tr('settings.fontStyle')), trailing: picker);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('settings.fontStyle')),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: picker),
        ],
      ),
    );
  }

  Widget _themeButton(BuildContext context, String theme, IconData icon, String currentTheme) {
    final isSelected = theme == currentTheme;
    return InkWell(
      onTap: () => context.read<SettingsBloc>().add(UpdateTheme(theme)),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.amber[100] : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? Colors.amber : Colors.grey.shade300),
        ),
        child: Icon(
          icon,
          color: isSelected ? Colors.amber[800] : Colors.grey,
        ),
      ),
    );
  }

  void _showCityPicker(BuildContext context, String currentCity) {
    final cities = panchangCities;
    String searchQuery = '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            final filteredCities = cities
                .where((c) => c.toLowerCase().contains(searchQuery.toLowerCase()))
                .toList();

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.6,
              maxChildSize: 0.9,
              builder: (_, scrollController) => Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(context.tr('settings.selectCity'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: context.tr('settings.searchCityHint'),
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 0),
                      ),
                      onChanged: (val) {
                        setState(() {
                          searchQuery = val;
                        });
                      },
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      itemCount: filteredCities.length,
                      itemBuilder: (_, i) {
                        final city = filteredCities[i];
                        final isSelected = city == currentCity;
                        return ListTile(
                          title: Text(city),
                          trailing: isSelected ? Icon(Icons.check, color: Colors.amber[700]) : null,
                          onTap: () {
                            context.read<SettingsBloc>().add(UpdatePanchangCity(city));
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// English / Kannada. Saved on the phone and applied at once, everywhere.
class _LanguageChoice extends StatelessWidget {
  const _LanguageChoice();

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: SizedBox(
        width: double.infinity,
        child: SegmentedButton<String>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: 'en',
              label: Text(tr('lang.name.en'), style: const TextStyle(fontSize: 18)),
            ),
            ButtonSegment(
              value: 'kn',
              label: Text(
                tr('lang.name.kn'),
                style: const TextStyle(fontFamily: 'notosanskannada', fontSize: 18),
              ),
            ),
          ],
          selected: {tr.lang},
          onSelectionChanged: (choice) => context.read<LanguageCubit>().choose(choice.first),
        ),
      ),
    );
  }
}
