import 'settings_enums.dart';

class AppSettings {
  const AppSettings({
    this.schemaVersion = currentSchemaVersion,
    this.updatedAt,
    this.masterAudioEnabled = true,
    this.masterVolume = 0.85,
    this.musicEnabled = false,
    this.musicVolume = 0.70,
    this.sfxEnabled = true,
    this.sfxVolume = 0.85,
    this.interfaceSoundsEnabled = true,
    this.hapticsEnabled = true,
    this.graphicsPreset = GraphicsQualityPreset.balanced,
    this.particlesEnabled = true,
    this.environmentalAnimationsEnabled = false,
    this.interfaceAnimationsEnabled = true,
    this.tutorialGuidanceEnabled = true,
    this.contextualHintsEnabled = true,
    this.sortingFeedbackEnabled = true,
    this.confirmExitMission = true,
    this.confirmRestartMission = true,
    this.textScale = TextScaleOption.standard,
    this.highContrastEnabled = false,
    this.reducedMotionEnabled = false,
    this.enhancedWasteIdentification = false,
    this.achievementNotificationsEnabled = true,
    this.rewardNotificationsEnabled = true,
    this.learningRecommendationsEnabled = true,
  });

  static const int currentSchemaVersion = 1;

  final int schemaVersion;
  final DateTime? updatedAt;

  // Audio & Haptics
  final bool masterAudioEnabled;
  final double masterVolume;
  final bool musicEnabled;
  final double musicVolume;
  final bool sfxEnabled;
  final double sfxVolume;
  final bool interfaceSoundsEnabled;
  final bool hapticsEnabled;

  // Graphics & Display
  final GraphicsQualityPreset graphicsPreset;
  final bool particlesEnabled;
  final bool environmentalAnimationsEnabled;
  final bool interfaceAnimationsEnabled;

  // Gameplay
  final bool tutorialGuidanceEnabled;
  final bool contextualHintsEnabled;
  final bool sortingFeedbackEnabled;
  final bool confirmExitMission;
  final bool confirmRestartMission;

  // Accessibility
  final TextScaleOption textScale;
  final bool highContrastEnabled;
  final bool reducedMotionEnabled;
  final bool enhancedWasteIdentification;

  // Notifications
  final bool achievementNotificationsEnabled;
  final bool rewardNotificationsEnabled;
  final bool learningRecommendationsEnabled;

  double get effectiveSfxVolume =>
      masterAudioEnabled && sfxEnabled
          ? (masterVolume * sfxVolume).clamp(0.0, 1.0)
          : 0.0;

  double get effectiveUiVolume =>
      masterAudioEnabled && sfxEnabled && interfaceSoundsEnabled
          ? (masterVolume * sfxVolume).clamp(0.0, 1.0)
          : 0.0;

  double get effectiveMusicVolume =>
      masterAudioEnabled && musicEnabled
          ? (masterVolume * musicVolume).clamp(0.0, 1.0)
          : 0.0;

  bool get effectiveParticles => particlesEnabled && !reducedMotionEnabled;
  bool get effectiveEnvironmentalAnimations =>
      environmentalAnimationsEnabled && !reducedMotionEnabled;
  bool get effectiveInterfaceAnimations =>
      interfaceAnimationsEnabled && !reducedMotionEnabled;

  GraphicsQualityPreset resolvePreset() {
    if (!particlesEnabled &&
        !environmentalAnimationsEnabled &&
        !interfaceAnimationsEnabled) {
      return GraphicsQualityPreset.batterySaver;
    }
    if (particlesEnabled &&
        !environmentalAnimationsEnabled &&
        interfaceAnimationsEnabled) {
      return GraphicsQualityPreset.balanced;
    }
    if (particlesEnabled &&
        environmentalAnimationsEnabled &&
        interfaceAnimationsEnabled) {
      return GraphicsQualityPreset.highQuality;
    }
    return GraphicsQualityPreset.custom;
  }

  AppSettings applyGraphicsPreset(GraphicsQualityPreset preset) {
    return switch (preset) {
      GraphicsQualityPreset.batterySaver => copyWith(
        graphicsPreset: GraphicsQualityPreset.batterySaver,
        particlesEnabled: false,
        environmentalAnimationsEnabled: false,
        interfaceAnimationsEnabled: false,
      ),
      GraphicsQualityPreset.balanced => copyWith(
        graphicsPreset: GraphicsQualityPreset.balanced,
        particlesEnabled: true,
        environmentalAnimationsEnabled: false,
        interfaceAnimationsEnabled: true,
      ),
      GraphicsQualityPreset.highQuality => copyWith(
        graphicsPreset: GraphicsQualityPreset.highQuality,
        particlesEnabled: true,
        environmentalAnimationsEnabled: true,
        interfaceAnimationsEnabled: true,
      ),
      GraphicsQualityPreset.custom => copyWith(
        graphicsPreset: resolvePreset(),
      ),
    };
  }

  AppSettings copyWith({
    int? schemaVersion,
    DateTime? updatedAt,
    bool? masterAudioEnabled,
    double? masterVolume,
    bool? musicEnabled,
    double? musicVolume,
    bool? sfxEnabled,
    double? sfxVolume,
    bool? interfaceSoundsEnabled,
    bool? hapticsEnabled,
    GraphicsQualityPreset? graphicsPreset,
    bool? particlesEnabled,
    bool? environmentalAnimationsEnabled,
    bool? interfaceAnimationsEnabled,
    bool? tutorialGuidanceEnabled,
    bool? contextualHintsEnabled,
    bool? sortingFeedbackEnabled,
    bool? confirmExitMission,
    bool? confirmRestartMission,
    TextScaleOption? textScale,
    bool? highContrastEnabled,
    bool? reducedMotionEnabled,
    bool? enhancedWasteIdentification,
    bool? achievementNotificationsEnabled,
    bool? rewardNotificationsEnabled,
    bool? learningRecommendationsEnabled,
  }) {
    final next = AppSettings(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      updatedAt: updatedAt ?? this.updatedAt,
      masterAudioEnabled: masterAudioEnabled ?? this.masterAudioEnabled,
      masterVolume: _clampVolume(masterVolume ?? this.masterVolume),
      musicEnabled: musicEnabled ?? this.musicEnabled,
      musicVolume: _clampVolume(musicVolume ?? this.musicVolume),
      sfxEnabled: sfxEnabled ?? this.sfxEnabled,
      sfxVolume: _clampVolume(sfxVolume ?? this.sfxVolume),
      interfaceSoundsEnabled:
          interfaceSoundsEnabled ?? this.interfaceSoundsEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      graphicsPreset: graphicsPreset ?? this.graphicsPreset,
      particlesEnabled: particlesEnabled ?? this.particlesEnabled,
      environmentalAnimationsEnabled:
          environmentalAnimationsEnabled ?? this.environmentalAnimationsEnabled,
      interfaceAnimationsEnabled:
          interfaceAnimationsEnabled ?? this.interfaceAnimationsEnabled,
      tutorialGuidanceEnabled:
          tutorialGuidanceEnabled ?? this.tutorialGuidanceEnabled,
      contextualHintsEnabled:
          contextualHintsEnabled ?? this.contextualHintsEnabled,
      sortingFeedbackEnabled:
          sortingFeedbackEnabled ?? this.sortingFeedbackEnabled,
      confirmExitMission: confirmExitMission ?? this.confirmExitMission,
      confirmRestartMission:
          confirmRestartMission ?? this.confirmRestartMission,
      textScale: textScale ?? this.textScale,
      highContrastEnabled: highContrastEnabled ?? this.highContrastEnabled,
      reducedMotionEnabled: reducedMotionEnabled ?? this.reducedMotionEnabled,
      enhancedWasteIdentification:
          enhancedWasteIdentification ?? this.enhancedWasteIdentification,
      achievementNotificationsEnabled:
          achievementNotificationsEnabled ??
          this.achievementNotificationsEnabled,
      rewardNotificationsEnabled:
          rewardNotificationsEnabled ?? this.rewardNotificationsEnabled,
      learningRecommendationsEnabled:
          learningRecommendationsEnabled ?? this.learningRecommendationsEnabled,
    );
    if (graphicsPreset == null &&
        (particlesEnabled != null ||
            environmentalAnimationsEnabled != null ||
            interfaceAnimationsEnabled != null)) {
      return AppSettings(
        schemaVersion: next.schemaVersion,
        updatedAt: next.updatedAt,
        masterAudioEnabled: next.masterAudioEnabled,
        masterVolume: next.masterVolume,
        musicEnabled: next.musicEnabled,
        musicVolume: next.musicVolume,
        sfxEnabled: next.sfxEnabled,
        sfxVolume: next.sfxVolume,
        interfaceSoundsEnabled: next.interfaceSoundsEnabled,
        hapticsEnabled: next.hapticsEnabled,
        graphicsPreset: next.resolvePreset(),
        particlesEnabled: next.particlesEnabled,
        environmentalAnimationsEnabled: next.environmentalAnimationsEnabled,
        interfaceAnimationsEnabled: next.interfaceAnimationsEnabled,
        tutorialGuidanceEnabled: next.tutorialGuidanceEnabled,
        contextualHintsEnabled: next.contextualHintsEnabled,
        sortingFeedbackEnabled: next.sortingFeedbackEnabled,
        confirmExitMission: next.confirmExitMission,
        confirmRestartMission: next.confirmRestartMission,
        textScale: next.textScale,
        highContrastEnabled: next.highContrastEnabled,
        reducedMotionEnabled: next.reducedMotionEnabled,
        enhancedWasteIdentification: next.enhancedWasteIdentification,
        achievementNotificationsEnabled: next.achievementNotificationsEnabled,
        rewardNotificationsEnabled: next.rewardNotificationsEnabled,
        learningRecommendationsEnabled: next.learningRecommendationsEnabled,
      );
    }
    return next;
  }

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    if (updatedAt != null) 'updatedAt': updatedAt!.toUtc().toIso8601String(),
    'masterAudioEnabled': masterAudioEnabled,
    'masterVolume': masterVolume,
    'musicEnabled': musicEnabled,
    'musicVolume': musicVolume,
    'sfxEnabled': sfxEnabled,
    'sfxVolume': sfxVolume,
    'interfaceSoundsEnabled': interfaceSoundsEnabled,
    'hapticsEnabled': hapticsEnabled,
    'graphicsPreset': graphicsPreset.name,
    'particlesEnabled': particlesEnabled,
    'environmentalAnimationsEnabled': environmentalAnimationsEnabled,
    'interfaceAnimationsEnabled': interfaceAnimationsEnabled,
    'tutorialGuidanceEnabled': tutorialGuidanceEnabled,
    'contextualHintsEnabled': contextualHintsEnabled,
    'sortingFeedbackEnabled': sortingFeedbackEnabled,
    'confirmExitMission': confirmExitMission,
    'confirmRestartMission': confirmRestartMission,
    'textScale': textScale.name,
    'highContrastEnabled': highContrastEnabled,
    'reducedMotionEnabled': reducedMotionEnabled,
    'enhancedWasteIdentification': enhancedWasteIdentification,
    'achievementNotificationsEnabled': achievementNotificationsEnabled,
    'rewardNotificationsEnabled': rewardNotificationsEnabled,
    'learningRecommendationsEnabled': learningRecommendationsEnabled,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    const defaults = AppSettings();
    final rawUpdatedAt = json['updatedAt'];
    DateTime? parsedDate;
    if (rawUpdatedAt is String) {
      parsedDate = DateTime.tryParse(rawUpdatedAt);
    }
    final particles = _readBool(
      json['particlesEnabled'],
      defaults.particlesEnabled,
    );
    final envAnim = _readBool(
      json['environmentalAnimationsEnabled'],
      defaults.environmentalAnimationsEnabled,
    );
    final uiAnim = _readBool(
      json['interfaceAnimationsEnabled'],
      defaults.interfaceAnimationsEnabled,
    );
    final parsed = AppSettings(
      schemaVersion: currentSchemaVersion,
      updatedAt: parsedDate,
      masterAudioEnabled: _readBool(
        json['masterAudioEnabled'],
        defaults.masterAudioEnabled,
      ),
      masterVolume: _readVolume(json['masterVolume'], defaults.masterVolume),
      musicEnabled: _readBool(json['musicEnabled'], defaults.musicEnabled),
      musicVolume: _readVolume(json['musicVolume'], defaults.musicVolume),
      sfxEnabled: _readBool(json['sfxEnabled'], defaults.sfxEnabled),
      sfxVolume: _readVolume(json['sfxVolume'], defaults.sfxVolume),
      interfaceSoundsEnabled: _readBool(
        json['interfaceSoundsEnabled'],
        defaults.interfaceSoundsEnabled,
      ),
      hapticsEnabled: _readBool(
        json['hapticsEnabled'],
        defaults.hapticsEnabled,
      ),
      graphicsPreset: GraphicsQualityPreset.fromName(
        json['graphicsPreset'] as String?,
      ),
      particlesEnabled: particles,
      environmentalAnimationsEnabled: envAnim,
      interfaceAnimationsEnabled: uiAnim,
      tutorialGuidanceEnabled: _readBool(
        json['tutorialGuidanceEnabled'],
        defaults.tutorialGuidanceEnabled,
      ),
      contextualHintsEnabled: _readBool(
        json['contextualHintsEnabled'],
        defaults.contextualHintsEnabled,
      ),
      sortingFeedbackEnabled: _readBool(
        json['sortingFeedbackEnabled'],
        defaults.sortingFeedbackEnabled,
      ),
      confirmExitMission: _readBool(
        json['confirmExitMission'],
        defaults.confirmExitMission,
      ),
      confirmRestartMission: _readBool(
        json['confirmRestartMission'],
        defaults.confirmRestartMission,
      ),
      textScale: TextScaleOption.fromName(json['textScale'] as String?),
      highContrastEnabled: _readBool(
        json['highContrastEnabled'],
        defaults.highContrastEnabled,
      ),
      reducedMotionEnabled: _readBool(
        json['reducedMotionEnabled'],
        defaults.reducedMotionEnabled,
      ),
      enhancedWasteIdentification: _readBool(
        json['enhancedWasteIdentification'],
        defaults.enhancedWasteIdentification,
      ),
      achievementNotificationsEnabled: _readBool(
        json['achievementNotificationsEnabled'],
        defaults.achievementNotificationsEnabled,
      ),
      rewardNotificationsEnabled: _readBool(
        json['rewardNotificationsEnabled'],
        defaults.rewardNotificationsEnabled,
      ),
      learningRecommendationsEnabled: _readBool(
        json['learningRecommendationsEnabled'],
        defaults.learningRecommendationsEnabled,
      ),
    );
    return parsed.copyWith(graphicsPreset: parsed.resolvePreset());
  }

  static bool _readBool(Object? raw, bool fallback) =>
      raw is bool ? raw : fallback;

  static double _readVolume(Object? raw, double fallback) {
    if (raw is num && raw.isFinite) {
      return _clampVolume(raw.toDouble());
    }
    return fallback;
  }

  static double _clampVolume(double value) {
    if (!value.isFinite) return 0.85;
    return value.clamp(0.0, 1.0);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSettings &&
        other.schemaVersion == schemaVersion &&
        other.masterAudioEnabled == masterAudioEnabled &&
        other.masterVolume == masterVolume &&
        other.musicEnabled == musicEnabled &&
        other.musicVolume == musicVolume &&
        other.sfxEnabled == sfxEnabled &&
        other.sfxVolume == sfxVolume &&
        other.interfaceSoundsEnabled == interfaceSoundsEnabled &&
        other.hapticsEnabled == hapticsEnabled &&
        other.graphicsPreset == graphicsPreset &&
        other.particlesEnabled == particlesEnabled &&
        other.environmentalAnimationsEnabled == environmentalAnimationsEnabled &&
        other.interfaceAnimationsEnabled == interfaceAnimationsEnabled &&
        other.tutorialGuidanceEnabled == tutorialGuidanceEnabled &&
        other.contextualHintsEnabled == contextualHintsEnabled &&
        other.sortingFeedbackEnabled == sortingFeedbackEnabled &&
        other.confirmExitMission == confirmExitMission &&
        other.confirmRestartMission == confirmRestartMission &&
        other.textScale == textScale &&
        other.highContrastEnabled == highContrastEnabled &&
        other.reducedMotionEnabled == reducedMotionEnabled &&
        other.enhancedWasteIdentification == enhancedWasteIdentification &&
        other.achievementNotificationsEnabled ==
            achievementNotificationsEnabled &&
        other.rewardNotificationsEnabled == rewardNotificationsEnabled &&
        other.learningRecommendationsEnabled == learningRecommendationsEnabled;
  }

  @override
  int get hashCode => Object.hashAll([
    schemaVersion,
    masterAudioEnabled,
    masterVolume,
    musicEnabled,
    musicVolume,
    sfxEnabled,
    sfxVolume,
    interfaceSoundsEnabled,
    hapticsEnabled,
    graphicsPreset,
    particlesEnabled,
    environmentalAnimationsEnabled,
    interfaceAnimationsEnabled,
    tutorialGuidanceEnabled,
    contextualHintsEnabled,
    sortingFeedbackEnabled,
    confirmExitMission,
    confirmRestartMission,
    textScale,
    highContrastEnabled,
    reducedMotionEnabled,
    enhancedWasteIdentification,
    achievementNotificationsEnabled,
    rewardNotificationsEnabled,
    learningRecommendationsEnabled,
  ]);
}
