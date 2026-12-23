import 'package:material_ui/material_ui.dart';

import '../models/payment_models.dart';
import '../services/payment_parser.dart';
import '../theme/awaz_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.status,
    required this.settings,
    required this.onUpdateSettings,
    required this.onSpeakSample,
    required this.onOpenTtsSettings,
    required this.onClearHistory,
    required this.diagnostics,
    required this.onRefreshDiagnostics,
    required this.onClearDiagnostics,
  });

  final ServiceStatus status;
  final SoundboxSettings settings;
  final ValueChanged<SoundboxSettings> onUpdateSettings;
  final ValueChanged<String> onSpeakSample;
  final VoidCallback onOpenTtsSettings;
  final VoidCallback onClearHistory;
  final DiagnosticsSnapshot diagnostics;
  final VoidCallback onRefreshDiagnostics;
  final VoidCallback onClearDiagnostics;

  @override
  Widget build(BuildContext context) {
    final sampleText = PaymentParser.buildUrduAnnouncement(
      walletNameUrdu: 'جاز کیش',
      amount: 1500,
      sender: settings.announceSender ? 'علی رضا' : null,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      children: [
        const Text(
          'Urdu Voice & Settings',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AwazTheme.ink,
          ),
        ),
        const SizedBox(height: 2),
        const Text(
          'Awaaz ki raftaar, volume aur safety filters set karein',
          style: TextStyle(color: AwazTheme.mutedInk, fontSize: 12.5),
        ),
        const SizedBox(height: 16),

        // Live Urdu preview card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AwazTheme.heroNight,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.record_voice_over_rounded,
                    color: AwazTheme.mint,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Urdu Announcement (${status.activeLocale})',
                    style: const TextStyle(
                      color: AwazTheme.mint,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text(
                    sampleText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => onSpeakSample(sampleText),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Sunain'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AwazTheme.mint,
                        foregroundColor: AwazTheme.heroNight,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (status.isAndroid)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onOpenTtsSettings,
                        icon: const Icon(Icons.settings_voice_rounded, size: 18),
                        label: const Text('TTS Voice'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Voice Controls Card
        _sectionCard(
          title: 'Voice Controls',
          children: [
            _sliderRow(
              title: 'Bolne ki Raftaar (Speed)',
              valueLabel: '${settings.speechRate.toStringAsFixed(2)}x',
              value: settings.speechRate,
              min: 0.6,
              max: 1.35,
              divisions: 15,
              onChanged: (v) => onUpdateSettings(settings.copyWith(speechRate: v)),
            ),
            const Divider(height: 20),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Bhejne wale ka naam bole'),
              subtitle: const Text('e.g. "جاز کیش پر علی رضا سے 500 روپے..."'),
              value: settings.announceSender,
              onChanged: (v) =>
                  onUpdateSettings(settings.copyWith(announceSender: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Alert Chime (Bell sound)'),
              subtitle: const Text('Bolne se pehle chhota chime bajaye'),
              value: settings.chimeEnabled,
              onChanged: (v) =>
                  onUpdateSettings(settings.copyWith(chimeEnabled: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Auto-Boost Volume'),
              subtitle: const Text(
                'Payment aate waqt Alarm & Media dono 100% kare',
              ),
              value: settings.boostVolume,
              onChanged: (v) =>
                  onUpdateSettings(settings.copyWith(boostVolume: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Extra Loud Boost (+14 dB)'),
              subtitle: const Text(
                'Dukaan/shor mein awaaz 2x tez karne ke liye LoudnessEnhancer',
              ),
              value: settings.extraLoudBoost,
              onChanged: (v) =>
                  onUpdateSettings(settings.copyWith(extraLoudBoost: v)),
            ),
            if (settings.boostVolume)
              _sliderRow(
                title: 'Alert Volume Level',
                valueLabel: '${settings.targetVolumePercent}%',
                value: settings.targetVolumePercent.toDouble(),
                min: 30,
                max: 100,
                divisions: 14,
                onChanged: (v) => onUpdateSettings(
                  settings.copyWith(targetVolumePercent: v.round()),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Repeat Announcement',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 1, label: Text('1x')),
                    ButtonSegment(value: 2, label: Text('2x')),
                  ],
                  selected: {settings.repeatCount},
                  onSelectionChanged: (s) => onUpdateSettings(
                    settings.copyWith(repeatCount: s.first),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Smart Filters
        _sectionCard(
          title: 'Smart Protection Filters',
          children: [
            _sliderRow(
              title: 'Minimum Amount Filter',
              valueLabel: settings.minAmount <= 0
                  ? 'All (Rs. 1+)'
                  : 'Rs. ${settings.minAmount.round()}+',
              value: settings.minAmount.clamp(0, 1000),
              min: 0,
              max: 1000,
              divisions: 20,
              onChanged: (v) =>
                  onUpdateSettings(settings.copyWith(minAmount: v)),
            ),
            const Divider(height: 20),
            _sliderRow(
              title: 'Duplicate Protection',
              valueLabel: '${settings.duplicateCooldownSeconds}s',
              value: settings.duplicateCooldownSeconds.toDouble().clamp(5, 60),
              min: 5,
              max: 60,
              divisions: 11,
              onChanged: (v) => onUpdateSettings(
                settings.copyWith(duplicateCooldownSeconds: v.round()),
              ),
            ),
            const Divider(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Quiet Hours (Raat ko khamosh)'),
              subtitle: Text(
                '${settings.quietStartHour}:00 se ${settings.quietEndHour}:00 tak awaaz band',
              ),
              value: settings.quietHoursEnabled,
              onChanged: (v) =>
                  onUpdateSettings(settings.copyWith(quietHoursEnabled: v)),
            ),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.shield_rounded, color: AwazTheme.emerald),
              title: Text(
                'OTP & Debit Alerts Blocked',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              subtitle: Text(
                'OTP codes, outgoing transfers, aur promotional messages kabhi nahi bolay jaate.',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Privacy & Data
        _sectionCard(
          title: 'Privacy & Data',
          children: [
            const Row(
              children: [
                Icon(Icons.lock_outline_rounded, color: AwazTheme.emeraldDark),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '100% Offline & Private — Aapki payment notifications ya SMS kisi server par upload nahi hote. Sara data sirf aapke phone mein rehta hai.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AwazTheme.mutedInk,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onClearHistory,
                icon: const Icon(Icons.delete_forever_outlined),
                label: const Text('Clear Payment History'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AwazTheme.danger,
                  side: BorderSide(
                    color: AwazTheme.danger.withValues(alpha: 0.35),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Live Soundbox Diagnostics
        _sectionCard(
          title: 'Live Soundbox Diagnostics',
          children: [
            _diagRow(
              'Background Service',
              diagnostics.foregroundRunning ? 'RUNNING' : 'STOPPED',
            ),
            _diagRow('Listener Connected', diagnostics.listenerConnectedAt),
            _diagRow('TTS Status', diagnostics.ttsState),
            if (status.alarmVolume.isNotEmpty)
              _diagRow(
                'Volumes (Alarm / Music)',
                '${status.alarmVolume}  •  ${status.musicVolume}',
              ),
            _diagRow('Last Speech', diagnostics.lastSpeechAt),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: onRefreshDiagnostics,
                    icon: const Icon(Icons.refresh_rounded, size: 17),
                    label: const Text('Refresh'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: onClearDiagnostics,
                  icon: const Icon(Icons.clear_all_rounded, size: 17),
                  label: const Text('Clear Logs'),
                ),
              ],
            ),
            if (diagnostics.logs.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AwazTheme.canvas,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: diagnostics.logs
                      .take(12)
                      .map(
                        (line) => Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(
                            line,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AwazTheme.ink,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _diagRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AwazTheme.mutedInk,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AwazTheme.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required List<Widget> children,
  }) {
    return Material(
      color: AwazTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AwazTheme.divider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: AwazTheme.ink,
              ),
            ),
            const SizedBox(height: 10),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _sliderRow({
    required String title,
    required String valueLabel,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(
              valueLabel,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AwazTheme.emeraldDark,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          activeColor: AwazTheme.emerald,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
