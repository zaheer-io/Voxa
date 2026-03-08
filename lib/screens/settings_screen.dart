import 'package:flutter/material.dart';

import '../constants/ui_constants.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool highQuality = true;
  bool dynamicWave = true;
  bool autoplaySuggestions = true;
  bool reduceAnimation = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: UiConstants.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    ),
                    Text(
                      'Settings',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    children: <Widget>[
                      _SettingsSwitchTile(
                        title: 'High Quality Streaming',
                        subtitle: 'Prefer better quality audio when available.',
                        value: highQuality,
                        onChanged: (bool value) => setState(() => highQuality = value),
                      ),
                      const SizedBox(height: 12),
                      _SettingsSwitchTile(
                        title: 'Dynamic Wave Animation',
                        subtitle: 'Enable animated wave in player progress.',
                        value: dynamicWave,
                        onChanged: (bool value) => setState(() => dynamicWave = value),
                      ),
                      const SizedBox(height: 12),
                      _SettingsSwitchTile(
                        title: 'Autoplay Suggestions',
                        subtitle: 'Allow quick play from suggested tracks.',
                        value: autoplaySuggestions,
                        onChanged: (bool value) =>
                            setState(() => autoplaySuggestions = value),
                      ),
                      const SizedBox(height: 12),
                      _SettingsSwitchTile(
                        title: 'Reduce Motion',
                        subtitle: 'Limit transition animations across the app.',
                        value: reduceAnimation,
                        onChanged: (bool value) => setState(() => reduceAnimation = value),
                      ),
                      const SizedBox(height: 16),
                      const GlassCard(
                        child: ListTile(
                          leading: Icon(Icons.info_outline_rounded),
                          title: Text('Jamendo Public API'),
                          subtitle: Text('No account required, streaming only.'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsSwitchTile extends StatelessWidget {
  const _SettingsSwitchTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        subtitle: Text(
          subtitle,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
