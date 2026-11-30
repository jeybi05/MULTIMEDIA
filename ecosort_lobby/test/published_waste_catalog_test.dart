import 'package:ecosort/data/published_waste_catalog.dart';
import 'package:ecosort/guide/models/archive_models.dart';
import 'package:ecosort/models/maze_material.dart';
import 'package:flutter_test/flutter_test.dart';

const customId = 'clean-card-stock';
const custom = {
  'name': 'Clean card stock',
  'description': 'Clean paper acquired during a campaign.',
  'category': 'recyclable',
  'mazeBin': 'paper',
  'image': 'https://example.test/specimens/card-stock.webp',
  'catcher': true,
  'maze': true,
};
const organic = {
  'name': 'Banana peel',
  'description': 'An organic specimen.',
  'category': 'biodegradable',
  'mazeBin': 'organic',
  'image': 'assets/expedition/games/waste/banana.webp',
  'catcher': true,
  'maze': true,
};

void main() {
  test(
    'approved pools use the published item and reject incompatible releases',
    () {
      final catalog = PublishedWasteCatalog.fromJson({
        'schema': 1,
        'version': 8,
        'items': {customId: custom, 'banana': organic},
        'levels': {
          'wc-sorting-basics': [customId],
          'maze-l1': [customId, 'banana'],
          'maze-l2': [customId],
          'incomplete': ['unknown'],
        },
      });
      expect(catalog.version, 8);
      final catcher = catalog.poolFor('wc-sorting-basics')!;
      expect(catcher.single.id, customId);
      expect(catcher.single.asset, custom['image']);
      final materials = [MazeMaterial.paper, MazeMaterial.organic];
      final maze = catalog.poolFor('maze-l1', materials: materials)!;
      expect(maze.map((entry) => entry.mazeMaterial), materials);
      expect(maze.last.asset, startsWith('assets/art/'));
      expect(catalog.poolFor('maze-l2', materials: materials), isNull);
      expect(catalog.poolFor('incomplete'), isNull);
      expect(
        () => PublishedWasteCatalog.fromJson({'schema': 2, 'version': 1}),
        throwsFormatException,
      );
    },
  );

  test(
    'a new published Archive specimen keeps actual mastery and bookmarks',
    () {
      final specimen = publishedWasteItem(customId, custom)!;
      final snapshot = ArchiveSnapshot(
        specimens: const [],
        recentViewIds: const [customId],
        policy: const MasteryPolicy(),
        hasRecordedGameplay: true,
        isDemoProfile: false,
        specimenStats: const {
          customId: SpecimenStats(
            itemId: customId,
            encounters: 6,
            correct: 5,
            incorrect: 1,
          ),
        },
        bookmarkedIds: const {customId},
      );
      final archive = snapshot.withPublishedContent(
        PublishedArchiveContent(
          catalog: [specimen],
          specimens: const {
            customId: {
              'guidance': 'Use your paper collection.',
              'safety': 'Keep the material dry.',
            },
          },
        ),
      );
      final found = archive.byId(customId)!;
      expect(found.isMastered, isTrue);
      expect(found.isBookmarked, isTrue);
      expect(found.disposalGuidance, 'Use your paper collection.');
      expect(found.safetyReminder, 'Keep the material dry.');
      expect(archive.recentlyViewed.single.id, customId);
    },
  );
}
