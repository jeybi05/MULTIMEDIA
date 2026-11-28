import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../waste_catcher/gameplay/sorting_audio.dart';
import '../services/settings_controller.dart';
import '../widgets/settings_widgets.dart';

class AudioSettingsScreen extends StatefulWidget {
  const AudioSettingsScreen({super.key});

  @override
  State<AudioSettingsScreen> createState() => _AudioSettingsScreenState();
}

class _AudioSettingsScreenState extends State<AudioSettingsScreen> {
  final SortingAudio _previewAudio = SortingAudio();
  bool _previewingMusic = false;

  @override
  void initState() {
    super.initState();
    unawaited(_previewAudio.prepare());
  }

  @override
  void dispose() {
    if (_previewingMusic) {
      _previewAudio.playing(false);
    }
    _previewAudio.dispose();
    super.dispose();
  }

  void _syncPreviewAudio(SettingsController controller) {
    _previewAudio.syncFromSettings(controller.state);
    if (_previewingMusic) {
      if (controller.state.effectiveMusicVolume <= 0) {
        _previewAudio.playing(false);
      } else {
        _previewAudio.updateMusicVolume();
      }
    }
  }

  void _toggleMusicPreview(SettingsController controller) {
    _previewAudio.syncFromSettings(controller.state);
    setState(() => _previewingMusic = !_previewingMusic);
    _previewAudio.playing(_previewingMusic);
  }

  @override
  Widget build(BuildContext context) {
    final controller = SettingsScope.of(context);
    final s = controller.state;
    _syncPreviewAudio(controller);

    return Scaffold(
      backgroundColor: OutpostColors.ink,
      body: OutpostBackdrop(
        child: SafeArea(
          child: ListView(
            key: const ValueKey('audio-settings-list'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              SettingsHeroBanner(
                eyebrow: 'COMMUNICATIONS & ACOUSTICS',
                title: 'Audio & Haptics',
                subtitle: 'Balance master output, ambient station music, sorting sound cues, and tactile feedback.',
                asset: 'assets/art/stations/catcher.webp',
                accent: GameColors.orange,
                onBack: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Master Control',
                accent: GameColors.orange,
              ),
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: GameColors.orange,
                ),
                child: Column(
                  children: [
                    SettingsToggleTile(
                      key: const ValueKey('audio-master-toggle'),
                      icon: Icons.volume_up_rounded,
                      title: 'Master Audio',
                      subtitle: 'Enable or mute all music, sound effects, and UI cues',
                      value: s.masterAudioEnabled,
                      accent: GameColors.orange,
                      onChanged: (v) async {
                        await controller.update(
                          (c) => c.copyWith(masterAudioEnabled: v),
                        );
                        _syncPreviewAudio(controller);
                      },
                    ),
                    const Divider(height: 1, color: Color(0x287EC2CD)),
                    SettingsSliderTile(
                      key: const ValueKey('audio-master-slider'),
                      title: 'Master Volume',
                      subtitle:
                          'Scales all application audio channels uniformly',
                      value: s.masterVolume,
                      enabled: s.masterAudioEnabled,
                      accent: GameColors.orange,
                      onChanged: (v) {
                        controller.update(
                          (c) => c.copyWith(masterVolume: v),
                          debounce: true,
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Music & Ambience',
                accent: GameColors.mint,
              ),
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: GameColors.mint,
                ),
                child: Column(
                  children: [
                    SettingsToggleTile(
                      key: const ValueKey('audio-music-toggle'),
                      icon: Icons.music_note_rounded,
                      title: 'Background Music',
                      subtitle: 'Station ambient tracks during active missions',
                      value: s.musicEnabled,
                      enabled: s.masterAudioEnabled,
                      accent: GameColors.mint,
                      onChanged: (v) async {
                        await controller.update(
                          (c) => c.copyWith(musicEnabled: v),
                        );
                        _syncPreviewAudio(controller);
                        if (!v && _previewingMusic) {
                          setState(() => _previewingMusic = false);
                        }
                      },
                    ),
                    const Divider(height: 1, color: Color(0x287EC2CD)),
                    SettingsSliderTile(
                      key: const ValueKey('audio-music-slider'),
                      title: 'Music Volume',
                      subtitle:
                          'Effective output: ${(s.effectiveMusicVolume * 100).round()}%',
                      value: s.musicVolume,
                      enabled: s.masterAudioEnabled && s.musicEnabled,
                      accent: GameColors.mint,
                      onChanged: (v) {
                        controller.update(
                          (c) => c.copyWith(musicVolume: v),
                          debounce: true,
                        );
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          key: const ValueKey('audio-preview-music-btn'),
                          onPressed: s.masterAudioEnabled && s.musicEnabled
                              ? () => _toggleMusicPreview(controller)
                              : null,
                          icon: Icon(
                            _previewingMusic
                                ? Icons.stop_circle_outlined
                                : Icons.play_circle_outline_rounded,
                          ),
                          label: Text(
                            _previewingMusic
                                ? 'Stop Music Preview'
                                : 'Preview Harbor Track',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Sound Effects & UI',
                accent: GameColors.gold,
              ),
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: GameColors.gold,
                ),
                child: Column(
                  children: [
                    SettingsToggleTile(
                      key: const ValueKey('audio-sfx-toggle'),
                      icon: Icons.surround_sound_rounded,
                      title: 'Sound Effects',
                      subtitle: 'Sorting feedback, countdowns, combos, and completions',
                      value: s.sfxEnabled,
                      enabled: s.masterAudioEnabled,
                      accent: GameColors.gold,
                      onChanged: (v) =>
                          controller.update((c) => c.copyWith(sfxEnabled: v)),
                    ),
                    const Divider(height: 1, color: Color(0x287EC2CD)),
                    SettingsSliderTile(
                      key: const ValueKey('audio-sfx-slider'),
                      title: 'SFX Volume',
                      subtitle:
                          'Effective output: ${(s.effectiveSfxVolume * 100).round()}%',
                      value: s.sfxVolume,
                      enabled: s.masterAudioEnabled && s.sfxEnabled,
                      accent: GameColors.gold,
                      onChanged: (v) {
                        controller.update(
                          (c) => c.copyWith(sfxVolume: v),
                          debounce: true,
                        );
                      },
                    ),
                    const Divider(height: 1, color: Color(0x287EC2CD)),
                    SettingsToggleTile(
                      key: const ValueKey('audio-ui-toggle'),
                      icon: Icons.touch_app_rounded,
                      title: 'Interface Sounds',
                      subtitle: 'Button taps and menu confirmation chimes',
                      value: s.interfaceSoundsEnabled,
                      enabled: s.masterAudioEnabled && s.sfxEnabled,
                      accent: GameColors.gold,
                      onChanged: (v) => controller.update(
                        (c) => c.copyWith(interfaceSoundsEnabled: v),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 2, 14, 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          key: const ValueKey('audio-test-sfx-btn'),
                          onPressed: s.effectiveSfxVolume > 0
                              ? () {
                                  _previewAudio.syncFromSettings(s);
                                  _previewAudio.cue('correct');
                                }
                              : null,
                          icon: const Icon(Icons.campaign_rounded),
                          label: const Text('Test Sound Cue'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const SettingsSectionHeader(
                'Tactile Feedback',
                accent: GameColors.lavender,
              ),
              Container(
                decoration: settingsPanelDecoration(
                  context,
                  accent: GameColors.lavender,
                ),
                child: Column(
                  children: [
                    SettingsToggleTile(
                      key: const ValueKey('audio-haptics-toggle'),
                      icon: Icons.vibration_rounded,
                      title: 'Haptic Feedback',
                      subtitle: 'Subtle tactile response on waste grabs, deliveries, and quiz answers',
                      value: s.hapticsEnabled,
                      accent: GameColors.lavender,
                      onChanged: (v) => controller.update(
                        (c) => c.copyWith(hapticsEnabled: v),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          key: const ValueKey('audio-test-haptic-btn'),
                          onPressed: s.hapticsEnabled
                              ? () {
                                  _previewAudio.syncFromSettings(s);
                                  _previewAudio.previewHaptic();
                                }
                              : null,
                          icon: const Icon(Icons.edgesensor_high_rounded),
                          label: const Text('Test Haptic Pulse'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
