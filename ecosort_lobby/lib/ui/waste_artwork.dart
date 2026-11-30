import 'package:flutter/material.dart';

bool isRemoteWasteArtwork(String location) =>
    Uri.tryParse(location)?.scheme == 'https';

ImageProvider<Object> wasteArtworkProvider(String location) =>
    isRemoteWasteArtwork(location)
    ? NetworkImage(location)
    : AssetImage(location);
