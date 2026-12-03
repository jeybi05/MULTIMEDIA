part of '../../main.dart';

enum _PlayerStatus {
  active('Enabled'),
  pending('Pending verification'),
  suspended('Suspended'),
  deactivated('Deactivated'),
  unknown('Unknown');

  const _PlayerStatus(this.label);
  final String label;
}

enum _PlayerAction {
  editProfile('Edit Profile', Icons.edit_outlined),
  suspend('Suspend Account', Icons.pause_circle_outline_rounded),
  reactivate('Reactivate Account', Icons.play_circle_outline_rounded),
  recoverPassword('Initiate Password Recovery', Icons.lock_reset_rounded),
  reviewSessions('Review Suspicious Sessions', Icons.manage_search_rounded),
  requestCorrection('Request Account Correction', Icons.fact_check_outlined),
  reviewCorrection('Review Correction', Icons.rule_outlined);

  const _PlayerAction(this.label, this.icon);
  final String label;
  final IconData icon;
}

enum _PlayerTab {
  overview('Overview', ''),
  progression('Progression', 'XP, rank, stars, and unlocked campaign levels'),
  gameHistory(
    'Game History',
    'Sessions, scores, accuracy, duration, and results',
  ),
  personalRecords(
    'Personal Records',
    'Best results from synced campaign sessions',
  ),
  learningProgress(
    'Learning Progress',
    'Campaign quiz answers and accuracy by topic',
  ),
  performance(
    'Performance',
    'Game-specific learning and performance statistics',
  ),
  wallet('EcoCoins Wallet', 'Current balance and transaction history'),
  collection('Collection', 'Owned cosmetics and acquisition dates'),
  equipment('Equipment', 'Currently equipped cosmetics'),
  achievements(
    'Achievements',
    'Locked, unlocked, claimed, and featured achievements',
  ),
  dailyChallenges('Daily Challenges', 'Mission progress and reward claims'),
  ecoArchive('Eco Archive', 'Discovered specimens and mastery statistics'),
  accountActivity(
    'Account Activity',
    'Authentication and account status history',
  );

  const _PlayerTab(this.label, this.description);
  final String label;
  final String description;

  IconData get icon => switch (this) {
    overview => Icons.badge_outlined,
    progression => Icons.trending_up_rounded,
    gameHistory => Icons.history_rounded,
    performance || learningProgress => Icons.insights_outlined,
    personalRecords => Icons.emoji_events_outlined,
    wallet => Icons.account_balance_wallet_outlined,
    collection => Icons.collections_bookmark_outlined,
    equipment => Icons.checkroom_outlined,
    achievements => Icons.emoji_events_outlined,
    dailyChallenges => Icons.event_available_outlined,
    ecoArchive => Icons.auto_stories_outlined,
    accountActivity => Icons.security_outlined,
  };
}

List<_PlayerAction> _playerActionsFor(_Player player) => [
  _PlayerAction.editProfile,
  player.status == _PlayerStatus.active ||
          (player.status == _PlayerStatus.pending &&
              player.permissions.contains(_PlayerAction.suspend))
      ? _PlayerAction.suspend
      : _PlayerAction.reactivate,
  _PlayerAction.recoverPassword,
  _PlayerAction.reviewSessions,
  _PlayerAction.requestCorrection,
  _PlayerAction.reviewCorrection,
];

bool _playerCan(_Player player, _PlayerAction action, {required bool demo}) =>
    demo
    ? action == _PlayerAction.editProfile ||
          action == _PlayerAction.suspend ||
          action == _PlayerAction.reactivate
    : player.permissions.contains(action);

class _Player {
  const _Player({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
    required this.status,
    this.registered,
    this.lastActive,
    this.online,
    this.avatarUrl,
    this.avatarId,
    this.level,
    this.rank,
    this.xp,
    this.stars,
    this.ecoCoins,
    this.walletEarned,
    this.walletSpent,
    this.gamesPlayed,
    this.quizAttempts,
    this.bestScore,
    this.streakDays,
    this.emailVerified,
    this.permissions = const {},
  });

  final String id;
  final String name;
  final String username;
  final String email;
  final _PlayerStatus status;
  final String? registered;
  DateTime? get registrationDate {
    final value = registered;
    if (value == null) return null;
    final iso = DateTime.tryParse(
      RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)
          ? '${value}T00:00:00Z'
          : value,
    );
    if (iso != null) return iso.toUtc();
    final match = RegExp(r'^([A-Za-z]{3}) (\d{1,2}), (\d{4})$')
        .firstMatch(value.trim());
    if (match == null) return null;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final month = months.indexOf(match[1]!) + 1;
    if (month == 0) return null;
    final day = int.parse(match[2]!);
    final date = DateTime.utc(int.parse(match[3]!), month, day);
    return date.month == month && date.day == day ? date : null;
  }

  final DateTime? lastActive;
  final bool? online;
  String get presenceLabel => switch (online) {
    true => 'Online',
    false => 'Offline',
    null => 'Unavailable',
  };
  final String? avatarUrl;
  final String? avatarId;
  final int? level;
  final String? rank;
  final int? xp;
  final int? stars;
  final int? ecoCoins;
  final int? walletEarned, walletSpent;
  final int? gamesPlayed;
  final int? quizAttempts;
  final int? bestScore;
  final int? streakDays;
  final bool? emailVerified;
  final Set<_PlayerAction> permissions;

  String? verificationLabel({required bool supabase}) =>
      switch (emailVerified) {
        true => 'Verified',
        false => 'Pending',
        null when status == _PlayerStatus.active && supabase => 'Verified',
        null when status == _PlayerStatus.pending => 'Pending',
        _ => null,
      };

  factory _Player.fromJson(Object? value) {
    final row = _playerObject(value);
    final status = row['status'];
    return _Player(
      id: row['id'] as String,
      name: row['displayName'] as String? ?? row['fullName'] as String,
      username: row['username'] as String,
      email: row['email'] as String,
      status: _PlayerStatus.values.firstWhere(
        (option) => option.name == status,
        orElse: () => _PlayerStatus.unknown,
      ),
      registered: row['registeredAt'] as String?,
      lastActive: DateTime.tryParse(row['lastActiveAt'] as String? ?? ''),
      online: row['online'] is bool ? row['online'] as bool : null,
      avatarUrl: row['avatarUrl'] as String?,
      avatarId: row['avatarId'] as String?,
      level: row['level'] as int?,
      rank: row['rank'] as String?,
      xp: row['xp'] as int?,
      stars: row['stars'] as int?,
      ecoCoins: row['ecoCoins'] as int?,
      walletEarned: row['walletEarned'] as int?,
      walletSpent: row['walletSpent'] as int?,
      gamesPlayed: row['gamesPlayed'] as int?,
      quizAttempts: row['quizAttempts'] as int?,
      bestScore: row['bestScore'] as int?,
      emailVerified: row['emailVerified'] as bool?,
      permissions: {
        if (row['permissions'] case final List<Object?> actions)
          for (final action in _PlayerAction.values)
            if (actions.contains(action.name)) action,
      },
    );
  }

  _Player copyWith({
    String? name,
    String? username,
    String? email,
    _PlayerStatus? status,
  }) => _Player(
    id: id,
    name: name ?? this.name,
    username: username ?? this.username,
    email: email ?? this.email,
    status: status ?? this.status,
    registered: registered,
    lastActive: lastActive,
    online: online,
    avatarUrl: avatarUrl,
    avatarId: avatarId,
    level: level,
    rank: rank,
    xp: xp,
    stars: stars,
    ecoCoins: ecoCoins,
    walletEarned: walletEarned,
    walletSpent: walletSpent,
    gamesPlayed: gamesPlayed,
    quizAttempts: quizAttempts,
    bestScore: bestScore,
    streakDays: streakDays,
    emailVerified: emailVerified,
    permissions: permissions,
  );
}

enum _PlayerColumn {
  id('PLAYER ID', 110),
  avatar('AVATAR', 72),
  fullName('PLAYER NAME', 170),
  username('USERNAME', 134),
  email('EMAIL', 238),
  registered('REGISTERED', 128),
  level('PLAYER LEVEL', 130),
  xp('XP', 94),
  stars('STARS', 95),
  ecoCoins('ECOCOINS', 120),
  gamesPlayed('GAMES PLAYED', 132),
  quizAttempts('QUIZ ATTEMPTS', 132),
  lastActive('LAST ACTIVE', 188),
  status('ACCOUNT STATUS', 122),
  presence('PRESENCE', 90),
  actions('ACTIONS', 116);

  const _PlayerColumn(this.label, this.width);
  final String label;
  final double width;

  Comparable<dynamic>? value(_Player player) => switch (this) {
    id => player.id.toLowerCase(),
    fullName => player.name.toLowerCase(),
    username => player.username.toLowerCase(),
    email => player.email.toLowerCase(),
    registered => player.registrationDate,
    level => player.level,
    xp => player.xp,
    stars => player.stars,
    ecoCoins => player.ecoCoins,
    gamesPlayed => player.gamesPlayed,
    quizAttempts => player.quizAttempts,
    lastActive => player.lastActive,
    status => player.status.label,
    presence => player.presenceLabel,
    avatar || actions => null,
  };

  bool get sortable => this != avatar && this != actions;
}

typedef _PlayerRecord = ({
  String title,
  Map<String, Object?> fields,
  bool flagged,
});
typedef _PlayerRoster = ({List<_Player> players, bool canExport});
typedef _PlayerProfile = ({
  _Player player,
  Map<_PlayerTab, List<_PlayerRecord>> sections,
});

Map<String, Object?> _playerObject(Object? value) =>
    value is Map<String, Object?>
    ? value
    : throw const FormatException('Expected a player JSON object.');

Map<String, Object?> _playerRecordFields(Object? value) {
  final fields = _playerObject(value);
  final sensitive = RegExp(
    r'password|credential|secret|token|servicerole|privatekey',
  );
  return {
    for (final MapEntry(:key, :value) in fields.entries)
      if (!sensitive.hasMatch(
        key.toLowerCase().replaceAll(RegExp(r'[^a-z]'), ''),
      ))
        if (value == null || value is String || value is num || value is bool)
          key: value
        else if (value is List<Object?>)
          key: value
              .where((item) => item is String || item is num || item is bool)
              .toList(),
  };
}

class _PlayerService {
  const _PlayerService(this.url, this.client) : supabase = null;
  const _PlayerService.supabase(this.supabase) : url = '', client = null;

  final String url;
  final http.Client? client;
  final SupabaseClient? supabase;

  Uri _uri([String? playerId, String? suffix]) {
    final base = Uri.base.resolve(url);
    if (base.host.isEmpty ||
        (base.scheme != 'http' && base.scheme != 'https')) {
      throw const FormatException('Expected an HTTP player service URL.');
    }
    if (playerId == null) return base;
    return base.replace(
      pathSegments: [
        ...base.pathSegments.where((segment) => segment.isNotEmpty),
        playerId,
        ?suffix,
      ],
    );
  }

  Future<Map<String, Object?>> _read(Uri uri) async {
    final response = await (client?.get ?? http.get)(
      uri,
      headers: const {'Accept': 'application/json'},
    ).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw const FormatException('Player records are unavailable.');
    }
    return _playerObject(jsonDecode(utf8.decode(response.bodyBytes)));
  }

  Future<_PlayerRoster?> roster() async {
    try {
      final database = supabase;
      final result = database == null
          ? await _read(_uri())
          : _playerObject(
              await database
                  .rpc('ecosort_players_admin_roster')
                  .timeout(const Duration(seconds: 15)),
            );
      return (
        players: (result['players'] as List<Object?>)
            .map(_Player.fromJson)
            .toList(),
        canExport: result['canExport'] == true,
      );
    } on Exception {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<_PlayerProfile?> profile(String playerId) async {
    try {
      final database = supabase;
      final result = database == null
          ? await _read(_uri(playerId))
          : await _databaseProfile(database, playerId);
      final player = _Player.fromJson(result['player']);
      if (player.id != playerId) {
        throw const FormatException('Unexpected player identifier.');
      }
      final tabs = _playerObject(
        result['sections'] ?? const <String, Object?>{},
      );
      return (
        player: player,
        sections: {
          for (final tab in _PlayerTab.values)
            if (tabs[tab.name] case final List<Object?> records)
              tab: records.map((value) {
                final row = _playerObject(value);
                return (
                  title: row['title'] as String,
                  fields: _playerRecordFields(row['fields']),
                  flagged: row['flagged'] == true,
                );
              }).toList(),
        },
      );
    } on Exception {
      return null;
    } on TypeError {
      return null;
    }
  }

  Future<Map<String, Object?>> _databaseProfile(
    SupabaseClient database,
    String playerId,
  ) async {
    Future<Map<String, Object?>> load(String function) async => _playerObject(
      await database.rpc(function, params: {'player_id': playerId})
          .timeout(const Duration(seconds: 15)),
    );
    try {
      return await load('ecosort_players_admin_full_profile');
    } on PostgrestException catch (error) {
      if (error.code != 'PGRST202') rethrow;
      return load('ecosort_players_admin_profile');
    }
  }

  Future<bool> submit(
    String playerId,
    _PlayerAction action,
    Map<String, String> fields, {
    String? operationId,
  }) async {
    try {
      if (supabase case final database?) {
        if (operationId == null) return false;
        final result = await database
            .rpc(
              'ecosort_players_admin_action',
              params: {
                'target_player': playerId,
                'operation_id': operationId,
                'action_name': action.name,
                'details': fields,
              },
            )
            .timeout(const Duration(seconds: 15));
        return result is Map<String, Object?> &&
            result['actionId'] == operationId;
      }
      final edit = action == _PlayerAction.editProfile;
      final send = edit
          ? (client?.patch ?? http.patch)
          : (client?.post ?? http.post);
      final response = await send(
        _uri(playerId, edit ? null : 'actions'),
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({if (!edit) 'action': action.name, ...fields}),
      ).timeout(const Duration(seconds: 15));
      return response.statusCode >= 200 && response.statusCode < 300;
    } on Exception {
      return false;
    }
  }
}

String _adminOperationId() {
  final random = math.Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

String _playerDate(BuildContext context, DateTime? date) {
  if (date == null) return '—';
  final local = date.toUtc();
  final labels = MaterialLocalizations.of(context);
  return '${labels.formatShortDate(local)} · ${labels.formatTimeOfDay(TimeOfDay.fromDateTime(local))} UTC';
}
