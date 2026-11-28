enum GraphicsQualityPreset {
  batterySaver(
    'Battery Saver',
    'Reduces particles, environmental motion, and heavy transitions.',
  ),
  balanced(
    'Balanced',
    'Crisp UI motion and sorting particles with calm backgrounds.',
  ),
  highQuality(
    'High Quality',
    'Enables all supported particles, ambient motion, and transitions.',
  ),
  custom(
    'Custom',
    'Tailored visual configuration using your individual toggles.',
  );

  const GraphicsQualityPreset(this.label, this.description);

  final String label;
  final String description;

  static GraphicsQualityPreset fromName(String? raw) {
    for (final value in values) {
      if (value.name == raw) return value;
    }
    return GraphicsQualityPreset.balanced;
  }
}

enum TextScaleOption {
  standard('Standard', 'Default Tideglass Outpost sizing (100%).', 1.0),
  large('Large', 'Increased readability across menus and labels (115%).', 1.15),
  extraLarge(
    'Extra Large',
    'Maximum comfort sizing for cards and briefings (130%).',
    1.30,
  );

  const TextScaleOption(this.label, this.description, this.factor);

  final String label;
  final String description;
  final double factor;

  static TextScaleOption fromName(String? raw) {
    for (final value in values) {
      if (value.name == raw) return value;
    }
    return TextScaleOption.standard;
  }
}
