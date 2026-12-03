import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/campaign_sync.dart';
import '../data/local_sorting_progress.dart';
import '../data/player_identity_gateway.dart';
import '../economy/reward_policy.dart';
import '../economy/eco_gateway.dart';
import '../economy/progress_rewards_gateway.dart';
import '../data/mock_lobby_repository.dart';
import '../models/lobby_data.dart';
import '../profile/models/profile_models.dart';

const onboardingChapters = 6;

enum ExpeditionPage { splash, recovery, welcome, identity, onboarding, lobby }

enum StartupStage {
  storage(0, 'Initializing Game Systems…'),
  discovery(.20, 'Checking Local Expeditions…'),
  restoring(.40, 'Restoring Expedition…'),
  newAdventure(.40, 'Preparing Your Adventure…'),
  preferences(.65, 'Loading Local Preferences…'),
  destination(.85, 'Preparing Your Adventure…'),
  ready(1, 'Expedition Ready!');

  const StartupStage(this.progress, this.label);

  final double progress;
  final String label;
}

abstract interface class ExpeditionStorage {
  Future<String?> read();
  Future<void> write(String value);
  Future<List<String>> campaignIds();
}

final class AndroidExpeditionStorage implements ExpeditionStorage {
  const AndroidExpeditionStorage(this.namespace);

  final String namespace;
  static const _channel = AndroidSortingProgressStorage.channel;

  @override
  Future<String?> read() =>
      _channel.invokeMethod<String>('readExpedition', namespace);

  @override
  Future<void> write(String value) => _channel.invokeMethod<void>(
    'writeExpedition',
    {'namespace': namespace, 'value': value},
  );

  @override
  Future<List<String>> campaignIds() async =>
      await _channel.invokeListMethod<String>('listCampaignProfiles') ??
      const [];
}

class UnsupportedExpeditionVersion implements Exception {
  const UnsupportedExpeditionVersion();
}

final class LocalExpedition {
  const LocalExpedition({
    required this.playerId,
    required this.active,
    required this.identityReady,
    required this.createdAt,
    required this.updatedAt,
    this.chapter = 0,
    this.completed = false,
    this.skipped = false,
  });

  final String playerId;
  final bool active, identityReady, completed, skipped;
  final int chapter;
  final DateTime createdAt, updatedAt;
  static const schemaVersion = 1;
  static const onboardingVersion = 1;

  static LocalExpedition decode(String value) {
    final json = jsonDecode(value);
    if (json is! Map<String, dynamic>) throw const FormatException();
    final version = json['version'];
    final tutorialVersion = json['onboardingVersion'];
    if ((version is int && version > schemaVersion) ||
        (tutorialVersion is int && tutorialVersion > onboardingVersion)) {
      throw const UnsupportedExpeditionVersion();
    }
    final id = json['playerId'];
    final chapter = json['chapter'];
    final active = json['active'];
    final identityReady = json['identityReady'];
    final completed = json['completed'];
    final skipped = json['skipped'];
    final createdAt = DateTime.tryParse(json['createdAt']?.toString() ?? '');
    final updatedAt = DateTime.tryParse(json['updatedAt']?.toString() ?? '');
    if (version != schemaVersion ||
        tutorialVersion != onboardingVersion ||
        id is! String ||
        chapter is! int ||
        chapter < 0 ||
        chapter >= onboardingChapters ||
        active is! bool ||
        identityReady is! bool ||
        completed is! bool ||
        skipped is! bool ||
        (completed && skipped) ||
        (!identityReady && (completed || skipped || chapter != 0)) ||
        createdAt == null ||
        updatedAt == null) {
      throw const FormatException();
    }
    return LocalExpedition(
      playerId: id,
      active: active,
      identityReady: identityReady,
      chapter: chapter,
      completed: completed,
      skipped: skipped,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  String encode() => jsonEncode({
    'version': schemaVersion,
    'playerId': playerId,
    'active': active,
    'identityReady': identityReady,
    'onboardingVersion': onboardingVersion,
    'chapter': chapter,
    'completed': completed,
    'skipped': skipped,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  });

  LocalExpedition update({
    bool? active,
    bool? identityReady,
    int? chapter,
    bool? completed,
    bool? skipped,
  }) => LocalExpedition(
    playerId: playerId,
    active: active ?? this.active,
    identityReady: identityReady ?? this.identityReady,
    chapter: chapter ?? this.chapter,
    completed: completed ?? this.completed,
    skipped: skipped ?? this.skipped,
    createdAt: createdAt,
    updatedAt: DateTime.now().toUtc(),
  );
}

final class ExpeditionController extends ChangeNotifier {
  ExpeditionController({
    required this.storage,
    required this.campaignStorage,
    required this.loadSettings,
    required this.flushSettings,
    required this.legacyId,
    required this.guestPrefix,
    this.campaignGateway,
    this.ecoGateway,
    this.progressRewardsGateway,
    this.identityGateway,
    this.accountStorage,
    this.signOutAccount,
    this.recordOnboarding,
    this.authenticatedAccount,
    Stream<String?>? authChanges,
  }) {
    _authSubscription = authChanges?.listen(
      _checkAccount,
      onError: (Object _, StackTrace _) {
        // A transport failure during token refresh is retried by Auth.
      },
    );
  }

  final ExpeditionStorage storage;
  final SortingProgressStorage Function(String) campaignStorage;
  final Future<void> Function() loadSettings, flushSettings;
  final String legacyId, guestPrefix;
  final CampaignGateway? campaignGateway;
  final EcoGateway? ecoGateway;
  final ProgressRewardsGateway? progressRewardsGateway;
  final PlayerIdentityGateway? identityGateway;
  final ExpeditionStorage Function(String)? accountStorage;
  final Future<void> Function()? signOutAccount;
  final Future<void> Function(String accountId, bool skipped)? recordOnboarding;
  final String? Function()? authenticatedAccount;
  StreamSubscription<String?>? _authSubscription;
  String? _accountId;
  LocalExpedition? _guestSession;
  Timer? _syncTimer;
  bool _syncing = false;
  bool _syncRequested = false;
  DateTime? _syncRetryAt;
  int _syncFailures = 0;
  bool get signedIn => _accountId != null;
  ExpeditionPage _page = ExpeditionPage.splash;
  StartupStage _stage = StartupStage.storage;
  StartupStage get stage => _stage;
  LocalExpedition? session;
  LocalSortingProgress? _progress;
  MockLobbyRepository? repository;
  LobbyData? snapshot;
  ({String displayName, String avatarId})? draftIdentity;
  String? error;
  bool busy = false;
  bool _disposed = false;
  int epoch = 0;
  ExpeditionPage get page => _page;

  static const _readTimeout = Duration(seconds: 8);

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  void _show(ExpeditionPage value) {
    if (_page != value) {
      _page = value;
      epoch++;
    }
  }

  void _advance(StartupStage value) {
    if (_stage == value) return;
    _stage = value;
    _emit();
  }

  bool _owns(String id) =>
      id == legacyId ||
      (id.startsWith(guestPrefix) &&
          RegExp(r'^[a-f0-9]{32}$').hasMatch(id.substring(guestPrefix.length)));

  Future<void> bootstrap({
    Future<String?> Function()? restoreAccount,
    Future<void> Function(ExpeditionPage destination)? prepareDestination,
  }) async {
    if (busy ||
        (_page != ExpeditionPage.splash && _page != ExpeditionPage.recovery) ||
        (_page == ExpeditionPage.splash && stage == StartupStage.ready)) {
      return;
    }
    await _operate(() async {
      _show(ExpeditionPage.splash);
      _advance(StartupStage.storage);
      final settings = loadSettings().timeout(_readTimeout);
      // Attach an error handler while campaign reads are in progress.
      final settingsReady = settings.then(
        (_) => true,
        onError: (Object _, StackTrace _) => false,
      );
      final raw = await storage.read().timeout(_readTimeout);
      LocalExpedition? found;
      bool damaged = false;
      if (raw != null) {
        try {
          found = LocalExpedition.decode(raw);
          if (!_owns(found.playerId)) throw const FormatException();
        } on FormatException {
          found = null;
          damaged = true;
        }
      }
      _advance(StartupStage.discovery);
      if (found == null) {
        final ids = (await storage.campaignIds().timeout(_readTimeout))
            .where(_owns)
            .toList();
        if (ids.length > 1 || (ids.isEmpty && damaged)) {
          throw const FormatException();
        }
        if (ids.isNotEmpty) {
          _advance(StartupStage.restoring);
          final id = ids.single;
          final legacy = id == legacyId;
          final now = DateTime.now().toUtc();
          final campaign = LocalSortingProgress(campaignStorage(id));
          await campaign.read().timeout(_readTimeout);
          final profile = await campaign.readPlayerProfile().timeout(
            _readTimeout,
          );
          if (!legacy && profile == null) throw const FormatException();
          found = LocalExpedition(
            playerId: id,
            active: legacy && !damaged,
            identityReady: true,
            createdAt: now,
            updatedAt: now,
            completed: legacy,
            chapter: legacy ? onboardingChapters - 1 : 0,
          );
        }
      }
      if (found != null) {
        _advance(StartupStage.restoring);
        final campaign = campaignStorage(found.playerId);
        if (found.identityReady &&
            await campaign.read().timeout(_readTimeout) == null) {
          throw const FormatException();
        }
        await _openCampaign(found.playerId);
        if (found.identityReady &&
            found.playerId != legacyId &&
            draftIdentity == null) {
          throw const FormatException();
        }
        if (!found.identityReady && draftIdentity != null) {
          // The profile write can survive interruption before its session write.
          found = found.update(identityReady: true);
        }
      } else {
        _advance(StartupStage.newAdventure);
      }
      _advance(StartupStage.preferences);
      if (!await settingsReady) throw const FormatException();
      if (found != null && found.encode() != raw) {
        if (_disposed) return;
        await storage.write(found.encode());
      }
      session = found;
      if (accountStorage != null) {
        final playerId = await restoreAccount?.call();
        if (playerId != null) await _openAccount(playerId);
      }
      _advance(StartupStage.destination);
      if (prepareDestination != null) {
        await prepareDestination(_destination).timeout(_readTimeout);
      }
      if (_disposed) return;
      _advance(StartupStage.ready);
      if (_accountId != null) syncCampaign();
      if (prepareDestination == null) _route();
    }, startup: true);
  }

  void finishStartupPresentation() {
    if (_disposed ||
        busy ||
        _page != ExpeditionPage.splash ||
        stage != StartupStage.ready) {
      return;
    }
    _route();
    _emit();
  }

  Future<void> _openCampaign(
    String id, {
    bool account = false,
    Future<void> Function(bool hasIdentity, bool guideFinished)? beforeOpen,
  }) async {
    final progress = LocalSortingProgress(
      campaignStorage(id),
      rewards: RewardPolicy(id),
      queueCampaignSessions: account && campaignGateway != null,
      onCampaignSessionSaved: account ? syncCampaign : null,
      ecoPlayer: account ? id.substring('account-'.length) : null,
      ecoGateway: account ? ecoGateway : null,
      progressRewardsGateway: account ? progressRewardsGateway : null,
      identityGateway: account ? identityGateway : null,
    );
    var guideFinished = false;
    if (account) {
      await progress
          .prepareAccountSync(campaignStorage('recovery-$id'))
          .timeout(_readTimeout);
      try {
        guideFinished = await progress.refreshPlayerIdentity();
      } on Exception {
        // Only a verified, account-scoped cache can distinguish an existing
        // profile from an unavailable first lookup.
        if (await progress.readPlayerProfile().timeout(_readTimeout) == null) {
          throw StateError('Could not load this account’s profile.');
        }
      }
    }
    final repo = MockLobbyRepository(
      newPlayer: id != 'demo-player',
      sortingProgress: progress,
      levelPresentation: {},
      modeAvailability: {},
    );
    final data = await repo.loadLobby().timeout(_readTimeout);
    final profile = await progress.readPlayerProfile().timeout(_readTimeout);
    await beforeOpen?.call(profile != null, guideFinished);
    _progress = progress;
    repository = repo;
    snapshot = data;
    draftIdentity = profile;
  }

  ExpeditionPage get _destination {
    final current = session;
    if (current == null || !current.active) {
      return ExpeditionPage.welcome;
    } else if (!current.identityReady) {
      return ExpeditionPage.identity;
    } else if (!current.completed && !current.skipped) {
      return ExpeditionPage.onboarding;
    } else {
      return ExpeditionPage.lobby;
    }
  }

  void _route() => _show(_destination);

  Future<void> startGuest() => _operate(() async {
    if (session != null || _page != ExpeditionPage.welcome) return;
    final random = Random.secure();
    final suffix = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final now = DateTime.now().toUtc();
    final next = LocalExpedition(
      playerId: '$guestPrefix$suffix',
      active: true,
      identityReady: false,
      createdAt: now,
      updatedAt: now,
    );
    await _openCampaign(next.playerId);
    await _store(next);
  });

  Future<void> openAccount(String playerId) async {
    if (accountStorage == null || _page != ExpeditionPage.welcome) return;
    await _operate(() async {
      await _openAccount(playerId);
      _route();
      syncCampaign();
    });
    if (error != null) throw StateError(error!);
  }

  Future<void> _openAccount(String playerId) async {
    if (authenticatedAccount != null && authenticatedAccount!() != playerId) {
      throw StateError('Sign in again to open this expedition.');
    }
    final account = accountStorage!(playerId);
    final raw = await account.read().timeout(_readTimeout);
    final id = 'account-$playerId';
    final now = DateTime.now().toUtc();
    final saved = raw == null
        ? LocalExpedition(
            playerId: id,
            active: true,
            identityReady: false,
            createdAt: now,
            updatedAt: now,
          )
        : LocalExpedition.decode(raw);
    if (saved.playerId != id) throw const FormatException();
    late LocalExpedition next;
    await _openCampaign(
      id,
      account: true,
      beforeOpen: (hasIdentity, guideFinished) async {
        if (saved.identityReady && !hasIdentity) {
          throw const FormatException();
        }
        next = saved.update(
          active: true,
          identityReady: hasIdentity,
          completed:
              saved.completed ||
              (hasIdentity && guideFinished && !saved.skipped),
        );
        await account.write(next.encode());
        if (authenticatedAccount != null &&
            authenticatedAccount!() != playerId) {
          throw StateError('Sign in again to open this expedition.');
        }
      },
    );
    if (_disposed) return;
    _guestSession = session;
    _accountId = playerId;
    session = next;
    _syncTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => syncCampaign(),
    );
  }

  void syncCampaign() {
    final account = _accountId;
    final gateway = campaignGateway;
    final progress = _progress;
    if (_disposed || account == null || gateway == null || progress == null) {
      return;
    }
    if (authenticatedAccount != null && authenticatedAccount!() != account) {
      _checkAccount(authenticatedAccount!());
      return;
    }
    if (_syncRetryAt case final retryAt?
        when DateTime.now().isBefore(retryAt)) {
      return;
    }
    if (_syncing) {
      _syncRequested = true;
      return;
    }
    _syncing = true;
    unawaited(() async {
      bool current() =>
          !_disposed &&
          _accountId == account &&
          identical(_progress, progress) &&
          (authenticatedAccount == null || authenticatedAccount!() == account);
      try {
        var unavailable = false;
        var changed = await syncCampaignRecords(
          gateway,
          progress,
          account,
          isActive: current,
          onUnavailable: () => unavailable = true,
        );
        if (current() && !unavailable) {
          try {
            changed = await progress.refreshEco() || changed;
          } on Exception {
            // Keep the last confirmed wallet while the service is unreachable.
          }
        }
        if (current()) {
          if (unavailable) {
            if (_syncFailures < 6) _syncFailures++;
            _syncRetryAt = DateTime.now().add(
              Duration(seconds: 5 * (1 << _syncFailures)),
            );
          } else {
            _syncFailures = 0;
            _syncRetryAt = null;
          }
        }
        if (changed && current()) {
          final updated = await repository!.loadLobby();
          if (current()) {
            snapshot = updated;
            _emit();
          }
        }
      } on Exception {
        // Saved sessions remain available even if refreshing the lobby fails.
      } finally {
        _syncing = false;
        if (_syncRequested) {
          _syncRequested = false;
          syncCampaign();
        }
      }
    }());
  }

  void _checkAccount(String? authenticated) {
    if (_disposed ||
        _accountId == null ||
        _accountId == authenticated ||
        busy) {
      return;
    }
    unawaited(
      _operate(() async {
        await _closeAccount(revoke: false);
        error =
            'Your session ended. Sign in again to sync your saved gameplay.';
      }),
    );
  }

  Future<void> resume() => _operate(() async {
    final current = session;
    if (_page != ExpeditionPage.welcome || current == null || current.active) {
      return;
    }
    await _store(current.update(active: true));
  });

  Future<void> leaveIdentitySetup() => _operate(() async {
    final current = session;
    if (_page != ExpeditionPage.identity || current == null) return;
    if (signedIn) {
      await _closeAccount();
    } else {
      await _store(current.update(active: false));
    }
  });

  Future<void> setupIdentity(String name, String avatarId) =>
      _operate(() async {
        final current = session;
        if (_page != ExpeditionPage.identity || current == null) return;
        final clean = name.trim();
        if (clean.runes.length < 2 ||
            clean.runes.length > 24 ||
            RegExp(r'[\x00-\x1F\x7F]').hasMatch(clean) ||
            !explorerAvatars.any((avatar) => avatar.id == avatarId)) {
          throw const FormatException();
        }
        await _progress!.savePlayerProfile(
          displayName: clean,
          avatarId: avatarId,
        );
        draftIdentity = (displayName: clean, avatarId: avatarId);
        snapshot = await repository!.loadLobby();
        await _store(current.update(identityReady: true));
      });

  Future<void> advanceOnboarding({bool back = false, bool skip = false}) =>
      _operate(() async {
        final current = session;
        if (_page != ExpeditionPage.onboarding || current == null) return;
        if (back && current.chapter == 0) return;
        if (skip || (!back && current.chapter == onboardingChapters - 1)) {
          final account = _accountId;
          await _store(current.update(skipped: skip, completed: !skip));
          if (account != null && account == _accountId) {
            await recordOnboarding?.call(account, skip);
          }
        } else {
          await _store(
            current.update(chapter: current.chapter + (back ? -1 : 1)),
          );
        }
      });

  Future<void> signOut() => _operate(() async {
    final current = session;
    if (_page != ExpeditionPage.lobby || current == null) return;
    if (signedIn) {
      try {
        await flushSettings();
      } finally {
        await _closeAccount();
      }
      return;
    }
    await flushSettings();
    await refreshSnapshot();
    await _store(current.update(active: false));
  });

  Future<void> _closeAccount({bool revoke = true}) async {
    _syncTimer?.cancel();
    _syncRetryAt = null;
    _syncFailures = 0;
    _syncRequested = false;
    _accountId = null;
    final accountProgress = _progress;
    session = _guestSession;
    _guestSession = null;
    _progress = null;
    repository = null;
    snapshot = null;
    draftIdentity = null;
    _route();
    _emit();
    try {
      if (revoke) await signOutAccount?.call();
    } finally {
      if (session case final guest?) await _openCampaign(guest.playerId);
    }
    await accountProgress?.campaignSyncState();
  }

  Future<LobbyData> refreshSnapshot() async {
    final source = repository;
    if (source == null) throw StateError('No active expedition.');
    final data = await source.loadLobby();
    if (_disposed || !identical(repository, source)) {
      throw StateError('The expedition changed during refresh.');
    }
    snapshot = data;
    return data;
  }

  Future<void> _store(LocalExpedition next) async {
    if (_disposed) return;
    final account = _accountId;
    await (account == null ? storage : accountStorage!(account)).write(
      next.encode(),
    );
    if (_disposed) return;
    session = next;
    _route();
  }

  Future<void> _operate(
    Future<void> Function() action, {
    bool startup = false,
  }) async {
    if (busy || _disposed) return;
    busy = true;
    error = null;
    _emit();
    try {
      await action();
    } catch (_) {
      error = startup
          ? 'EcoSort could not open the expedition. Your saved records are still on this device.'
          : 'EcoSort could not save this change. Please try again.';
      if (startup) _show(ExpeditionPage.recovery);
    } finally {
      busy = false;
      _emit();
      if (authenticatedAccount != null) _checkAccount(authenticatedAccount!());
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _syncTimer?.cancel();
    unawaited(_authSubscription?.cancel());
    super.dispose();
  }
}
