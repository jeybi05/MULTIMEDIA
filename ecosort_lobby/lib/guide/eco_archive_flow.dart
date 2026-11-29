import 'dart:async';

import 'package:flutter/material.dart';

import '../models/level_definition.dart';
import '../theme/game_theme.dart';
import '../ui/game_controls.dart';
import 'data/archive_repository.dart';
import 'models/archive_models.dart';
import 'screens/classification_detail_screen.dart';
import 'screens/classification_library_screen.dart';
import 'screens/discovery_collection_screen.dart';
import 'screens/eco_archive_screen.dart';
import 'screens/learning_articles_screen.dart';
import 'screens/learning_journal_screen.dart';
import 'screens/quick_reference_screen.dart';
import 'screens/specimen_detail_screen.dart';
import 'screens/specimen_library_screen.dart';

class EcoArchiveFlow extends StatefulWidget {
  const EcoArchiveFlow({
    required this.repository,
    this.navigatorKey,
    this.loadPublishedContent,
    super.key,
  });

  final EcoArchiveRepository repository;
  final GlobalKey<NavigatorState>? navigatorKey;
  final Future<PublishedArchiveContent?> Function()? loadPublishedContent;

  @override
  State<EcoArchiveFlow> createState() => EcoArchiveFlowState();
}

class EcoArchiveFlowState extends State<EcoArchiveFlow> {
  late final GlobalKey<NavigatorState> _navKey =
      widget.navigatorKey ?? GlobalKey<NavigatorState>();
  final ValueNotifier<ArchiveSnapshot?> _snapshot = ValueNotifier(null);
  String? _error;
  PublishedArchiveContent _content = const PublishedArchiveContent();
  int _contentRequest = 0;
  ArchiveSnapshot? _localSnapshot;

  void _showSnapshot(ArchiveSnapshot snapshot) {
    _localSnapshot = snapshot;
    _snapshot.value = snapshot.withPublishedContent(_content);
  }

  Future<void> _refreshContent(
    Future<PublishedArchiveContent?> Function() load,
  ) async {
    final request = ++_contentRequest;
    final published = await load();
    if (!mounted || request != _contentRequest || published == null) return;
    _content = published;
    if (_localSnapshot case final snapshot?) _showSnapshot(snapshot);
  }

  @override
  void initState() {
    super.initState();
    unawaited(refresh());
  }

  @override
  void dispose() {
    _snapshot.dispose();
    super.dispose();
  }

  Future<void> refresh() async {
    if (widget.loadPublishedContent case final load?) {
      unawaited(_refreshContent(load));
    }
    try {
      final loaded = await widget.repository.loadArchive();
      if (!mounted) return;
      _error = null;
      _showSnapshot(loaded);
    } catch (_) {
      if (!mounted) return;
      _error = 'Eco Archive data could not load.';
      setState(() {});
    }
  }

  bool maybePop() {
    if (_navKey.currentState?.canPop() == true) {
      _navKey.currentState!.pop();
      return true;
    }
    return false;
  }

  Future<void> _toggleBookmark(String itemId) async {
    final updated = await widget.repository.toggleBookmark(itemId);
    if (mounted) _showSnapshot(updated);
  }

  void _openSpecimen(ArchiveSpecimen specimen) {
    unawaited(
      widget.repository.recordViewed(specimen.id).then((updated) {
        if (mounted) _showSnapshot(updated);
      }),
    );
    _push(
      'specimen-${specimen.id}',
      (snap) => SpecimenDetailScreen(
        specimenId: specimen.id,
        snapshot: snap,
        onToggleBookmark: _toggleBookmark,
        onSelectRelated: _openSpecimen,
      ),
    );
  }

  void _openClassification(WasteClassification category) {
    _push(
      'classification-${category.name}',
      (snap) => ClassificationDetailScreen(
        category: category,
        snapshot: snap,
        onInspectSpecimen: _openSpecimen,
      ),
    );
  }

  void _push(String name, Widget Function(ArchiveSnapshot snap) builder) {
    _navKey.currentState?.push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: '/guide/$name'),
        builder: (_) => ValueListenableBuilder<ArchiveSnapshot?>(
          valueListenable: _snapshot,
          builder: (context, snap, _) {
            if (snap == null) {
              return const Scaffold(
                backgroundColor: GameColors.deep,
                body: Center(child: CircularProgressIndicator()),
              );
            }
            return builder(snap);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ArchiveSnapshot?>(
      valueListenable: _snapshot,
      builder: (context, snap, _) {
        if (snap == null) {
          return Center(
            child: _error != null
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, style: GameType.text(15)),
                        const SizedBox(height: 10),
                        GameAction('Try Again', onPressed: refresh),
                      ],
                    ),
                  )
                : const CircularProgressIndicator(
                    semanticsLabel: 'Loading Eco Archive',
                  ),
          );
        }

        return Navigator(
          key: _navKey,
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            settings: const RouteSettings(name: '/guide/archive'),
            builder: (_) => ValueListenableBuilder<ArchiveSnapshot?>(
              valueListenable: _snapshot,
              builder: (context, live, _) => EcoArchiveScreen(
                snapshot: live ?? snap,
                onRefresh: refresh,
                onOpenSearch: () => _push(
                  'specimens-search',
                  (s) => SpecimenLibraryScreen(
                    snapshot: s,
                    initialFocusSearch: true,
                    onInspectSpecimen: _openSpecimen,
                  ),
                ),
                onOpenClassifications: () => _push(
                  'classifications',
                  (s) => ClassificationLibraryScreen(
                    snapshot: s,
                    onSelectCategory: _openClassification,
                  ),
                ),
                onOpenSpecimens: () => _push(
                  'specimens',
                  (s) => SpecimenLibraryScreen(
                    snapshot: s,
                    onInspectSpecimen: _openSpecimen,
                  ),
                ),
                onOpenCollection: () => _push(
                  'collection',
                  (s) => DiscoveryCollectionScreen(
                    snapshot: s,
                    onInspectSpecimen: _openSpecimen,
                  ),
                ),
                onOpenJournal: () => _push(
                  'journal',
                  (s) => LearningJournalScreen(
                    snapshot: s,
                    onInspectSpecimen: _openSpecimen,
                    onOpenClassification: _openClassification,
                  ),
                ),
                onOpenQuickReference: () => _push(
                  'quick-reference',
                  (snapshot) => QuickReferenceScreen(content: snapshot.content),
                ),
                onOpenArticles: () => _push(
                  'articles',
                  (snapshot) => LearningArticlesScreen(
                    articles: snapshot.content.articles,
                  ),
                ),
                onInspectSpecimen: _openSpecimen,
              ),
            ),
          ),
        );
      },
    );
  }
}
