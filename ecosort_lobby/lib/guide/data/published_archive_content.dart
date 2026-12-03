import 'package:supabase/supabase.dart';

import '../../data/published_waste_catalog.dart';
import '../../expedition/supabase_auth_repository.dart';
import '../models/archive_models.dart';

ArchiveEntries _readEntries(Object? value) {
  if (value is! Map<String, dynamic>) {
    throw const FormatException('Invalid Eco Archive feed.');
  }
  return {
    for (final entry in value.entries)
      if (entry.value case final Map<String, dynamic> fields)
        entry.key: {
          for (final field in fields.entries)
            if (field.value case final String text when text.trim().isNotEmpty)
              field.key: text,
        },
  };
}

Future<PublishedArchiveContent?> loadPublishedArchiveContent() async {
  final client = mobileSupabase;
  if (client == null) return null;
  const timeout = Duration(seconds: 5);
  try {
    try {
      final response = await client
          .rpc('ecosort_archive_content')
          .timeout(timeout);
      if (response is! Map<String, dynamic>) return null;
      final classifications = _readEntries(response['classifications']);
      final bucket = client.storage.from('waste-catalog-images');
      for (final category in classifications.values) {
        final path = category.remove('artwork');
        if (path != null &&
            RegExp(r'^[0-9a-f-]{36}/[0-9a-f-]{36}\.(png|jpg|webp)$').hasMatch(path)) {
          category['artwork'] = bucket.getPublicUrl(path);
        }
      }
      return PublishedArchiveContent(
        specimens: _readEntries(response['specimens']),
        classifications: classifications,
        articles: _readEntries(response['articles']),
        catalog: [
          if (response['specimenCatalog'] case final Map<String, dynamic> items)
            for (final entry in items.entries)
              if (entry.value case final Map<String, dynamic> record)
                ?publishedWasteItem(entry.key, record),
        ],
      );
    } on PostgrestException catch (error) {
      if (error.code != 'PGRST202') rethrow;
      final response = await client
          .rpc('ecosort_archive_guidance')
          .timeout(timeout);
      return PublishedArchiveContent(specimens: _readEntries(response));
    }
  } on Exception {
    return null;
  }
}
