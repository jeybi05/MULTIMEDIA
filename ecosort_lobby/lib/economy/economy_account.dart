import 'cosmetic_catalog.dart';

enum EcoTransactionType {
  firstClear,
  star,
  replay,
  perfect,
  level,
  stage,
  achievement,
  daily,
  bonus,
  purchase,
  migration,
  adjustment,
}

class EcoTransaction {
  const EcoTransaction({
    required this.key,
    required this.playerId,
    required this.type,
    required this.amount,
    required this.before,
    required this.after,
    required this.source,
    required this.at,
    required this.description,
  });

  factory EcoTransaction.fromJson(Map<String, dynamic> json) => EcoTransaction(
    key: json['key'] as String,
    playerId: json['playerId'] as String,
    type: EcoTransactionType.values.byName(json['type'] as String),
    amount: json['amount'] as int,
    before: json['before'] as int,
    after: json['after'] as int,
    source: json['source'] as String,
    at: DateTime.parse(json['at'] as String),
    description: json['description'] as String,
  );

  final String key, playerId, source, description;
  final EcoTransactionType type;
  final int amount, before, after;
  final DateTime at;

  Map<String, Object?> toJson() => {
    'version': 1,
    'id': '$playerId/$key',
    'key': key,
    'playerId': playerId,
    'type': type.name,
    'amount': amount,
    'before': before,
    'after': after,
    'source': source,
    'at': at.toIso8601String(),
    'description': description,
  };
}

class CosmeticOwnership {
  const CosmeticOwnership(this.source, this.at);
  factory CosmeticOwnership.fromJson(Map<String, dynamic> value) =>
      CosmeticOwnership(
        value['source'] as String,
        DateTime.parse(value['at'] as String),
      );
  final String source;
  final DateTime at;
  Map<String, Object> toJson() => {
    'source': source,
    'at': at.toIso8601String(),
  };
}

class EcoAccount {
  final sharedCosmetics = <String, CosmeticItem>{};

  EcoAccount(this.playerId, [Map<String, dynamic>? saved]) {
    if (saved == null) return;
    if (saved['version'] != 1 || saved['playerId'] != playerId) {
      throw const FormatException('Unsupported EcoCoin account.');
    }
    for (final entry in saved['ledger'] as List<dynamic>) {
      final transaction = EcoTransaction.fromJson(
        entry as Map<String, dynamic>,
      );
      if (transaction.playerId != playerId ||
          transaction.amount == 0 ||
          transaction.before != balance ||
          transaction.after != balance + transaction.amount ||
          transaction.after < 0 ||
          _ledger.containsKey(transaction.key)) {
        throw const FormatException('Invalid EcoCoin ledger.');
      }
      _ledger[transaction.key] = transaction;
      _balance = transaction.after;
      if (transaction.amount > 0) _earned += transaction.amount;
    }
    historical = saved['historical'] == true;
    for (final entry in _map(saved['owned']).entries) {
      owned[entry.key] = CosmeticOwnership.fromJson(
        entry.value as Map<String, dynamic>,
      );
    }
    equipped.addAll(_map(saved['equipped']).cast<String, String>());
    for (final offer
        in (saved['catalog'] as List? ?? const []).whereType<Map>()) {
      if (offer case {'included': true, 'id': final String id}) {
        includedItems.add(id);
      }
    }
    rewardXp = saved['rewardXp'] as int? ?? 0;
    if (rewardXp < 0) throw const FormatException('Invalid reward XP.');
    celebratedLevel = saved['celebratedLevel'] as int? ?? 1;
    latestDailyDate = saved['latestDailyDate'] as String?;
    seenItems.addAll(
      (saved['seenItems'] as List<dynamic>? ?? const []).cast<String>(),
    );
  }

  final String playerId;
  Map<int, String> rankNames = const {};
  final _ledger = <String, EcoTransaction>{};
  final owned = <String, CosmeticOwnership>{};
  final equipped = <String, String>{};
  final includedItems = <String>{};
  final seenItems = <String>{};
  bool historical = false;
  int rewardXp = 0;
  int celebratedLevel = 1;
  String? latestDailyDate;
  int _balance = 0;
  int _earned = 0;
  int get balance => _balance;
  int get earned => _earned;
  int get spent => _ledger.values
      .where((entry) => entry.type == EcoTransactionType.purchase)
      .fold(0, (total, entry) => total - entry.amount);
  List<EcoTransaction> get history => List.unmodifiable(_ledger.values);
  bool has(String key) => _ledger.containsKey(key);

  bool post(
    String key,
    EcoTransactionType type,
    int amount,
    String source,
    String description,
    DateTime at,
  ) {
    if (has(key) || amount == 0 || balance + amount < 0) return false;
    _ledger[key] = EcoTransaction(
      key: key,
      playerId: playerId,
      type: type,
      amount: amount,
      before: balance,
      after: balance + amount,
      source: source,
      at: at.toUtc(),
      description: description,
    );
    _balance += amount;
    if (amount > 0) _earned += amount;
    return true;
  }

  static Map<String, dynamic> _map(Object? value) =>
      value as Map<String, dynamic>? ?? const {};

  Map<String, Object?> toJson() => {
    'version': 1,
    'playerId': playerId,
    'historical': historical,
    'ledger': _ledger.values.map((entry) => entry.toJson()).toList(),
    'owned': {
      for (final entry in owned.entries) entry.key: entry.value.toJson(),
    },
    'equipped': equipped,
    'seenItems': seenItems.toList(),
    'rewardXp': rewardXp,
    'celebratedLevel': celebratedLevel,
    'latestDailyDate': latestDailyDate,
  };
}
