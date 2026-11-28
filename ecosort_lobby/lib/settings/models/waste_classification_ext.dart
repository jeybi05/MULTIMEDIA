import '../../models/level_definition.dart';

extension WasteClassificationCode on WasteClassification {
  /// Short categorical code for enhanced waste identification labels.
  String get code => switch (this) {
    WasteClassification.biodegradable => 'BIO',
    WasteClassification.recyclable => 'REC',
    WasteClassification.residual => 'RES',
    WasteClassification.special => 'SPW',
  };
}
