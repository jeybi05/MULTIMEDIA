import 'dart:typed_data';

import 'package:flutter/widgets.dart';

Widget cosmeticDropTarget({
  Key? key,
  required int maxBytes,
  required void Function(Uint8List bytes) onDrop,
  required void Function(String message) onError,
}) => SizedBox.shrink(key: key);
