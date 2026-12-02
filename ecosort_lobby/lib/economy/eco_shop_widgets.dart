import 'package:flutter/material.dart';

import '../theme/game_theme.dart';
import '../ui/game_controls.dart';
import '../ui/outpost_style.dart';
import 'cosmetic_catalog.dart';
import 'economy_account.dart';

/// Metallic gold EcoCoin currency emblem used across Shop, Collection, and Wallet.
class EcoCoinEmblem extends StatelessWidget {
  const EcoCoinEmblem({this.size = 20, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xfffff2a6), GameColors.gold, Color(0xffb57717)],
      ),
      border: Border.all(color: const Color(0xfffff7cc), width: 1.2),
      boxShadow: const [
        BoxShadow(color: Color(0x55000000), blurRadius: 4, offset: Offset(0, 1)),
      ],
    ),
    alignment: Alignment.center,
    child: Container(
      width: size * .52,
      height: size * .52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xff8e580c), width: 1.1),
      ),
    ),
  );
}

/// Compact pill displaying an EcoCoins amount with the metallic coin emblem.
class EcoCoinPill extends StatelessWidget {
  const EcoCoinPill(
    this.amount, {
    this.label,
    this.size = 15,
    this.highlight = GameColors.gold,
    super.key,
  });

  final int amount;
  final String? label;
  final double size;
  final Color highlight;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xcc052129),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: highlight.withValues(alpha: .55)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        EcoCoinEmblem(size: size + 3),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label == null
                ? compactNumber(amount)
                : '${compactNumber(amount)} $label',
            softWrap: true,
            style: GameType.text(size, color: highlight, weight: 820),
          ),
        ),
      ],
    ),
  );
}

/// Rarity pill badge with controlled metallic border and readable contrast.
class RarityPill extends StatelessWidget {
  const RarityPill(this.rarity, {this.compact = false, super.key});

  final CosmeticRarity rarity;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: compact ? 7 : 9,
      vertical: compact ? 2 : 4,
    ),
    decoration: BoxDecoration(
      color: rarity.tint.withValues(alpha: .16),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: rarity.tint.withValues(alpha: .7)),
    ),
    child: Text(
      rarity.label.toUpperCase(),
      style: outpostLabel(compact ? 9.5 : 10.5, color: rarity.tint),
    ),
  );
}

/// Custom branded EcoSort purchase confirmation dialog.
class EcoPurchaseDialog extends StatelessWidget {
  const EcoPurchaseDialog({
    required this.item,
    required this.balance,
    required this.preview,
    super.key,
  });

  final CosmeticItem item;
  final int balance;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    final price = item.price ?? 0;
    final remaining = balance - price;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: OutpostFrame(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    RarityPill(item.rarity),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.slot.label,
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: outpostLabel(10.5, color: OutpostColors.mist),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const OutpostTitle('Confirm Purchase', size: 22),
                const SizedBox(height: 10),
                Container(
                  height: 138,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: item.rarity.tint.withValues(alpha: .65),
                    ),
                    color: const Color(0xff062028),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: preview,
                ),
                const SizedBox(height: 10),
                Text(
                  item.name,
                  textAlign: TextAlign.center,
                  style: GameType.text(18, weight: 840),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: outpostGlass(context, radius: 13),
                  child: Column(
                    children: [
                      _BalanceRow('Current Balance', balance),
                      const SizedBox(height: 6),
                      _BalanceRow(
                        'Item Cost',
                        -price,
                        color: GameColors.orange,
                      ),
                      const Divider(color: OutpostColors.divider, height: 14),
                      _BalanceRow(
                        'After Purchase',
                        remaining,
                        color: remaining >= 0
                            ? OutpostColors.lime
                            : GameColors.orange,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                GameAction(
                  'Confirm Purchase',
                  key: const ValueKey('eco-confirm-purchase'),
                  branded: true,
                  onPressed: remaining >= 0
                      ? () => Navigator.pop(context, true)
                      : null,
                ),
                const SizedBox(height: 6),
                TextButton(
                  key: const ValueKey('eco-cancel-purchase'),
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BalanceRow extends StatelessWidget {
  const _BalanceRow(this.label, this.amount, {this.color = GameColors.gold});

  final String label;
  final int amount;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: GameType.text(13.5, color: OutpostColors.mist, weight: 650),
        ),
      ),
      const EcoCoinEmblem(size: 15),
      const SizedBox(width: 5),
      Text(
        amount < 0
            ? '-${compactNumber(amount.abs())}'
            : compactNumber(amount),
        style: GameType.text(14.5, color: color, weight: 820),
      ),
    ],
  );
}

/// Branded ledger transaction row replacing plain Material ListTile cards.
class EcoTransactionCard extends StatelessWidget {
  const EcoTransactionCard({
    required this.row,
    required this.dateLabel,
    this.artwork,
    super.key,
  });

  final EcoTransaction row;
  final String dateLabel;
  final Widget? artwork;

  @override
  Widget build(BuildContext context) {
    final positive = row.amount > 0;
    final tint = positive ? OutpostColors.lime : GameColors.orange;
    final icon = switch (row.type) {
      EcoTransactionType.purchase => Icons.shopping_bag_rounded,
      EcoTransactionType.achievement => Icons.emoji_events_rounded,
      EcoTransactionType.daily => Icons.wb_sunny_rounded,
      EcoTransactionType.level || EcoTransactionType.stage =>
        Icons.military_tech_rounded,
      EcoTransactionType.migration => Icons.history_rounded,
      _ => Icons.stars_rounded,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: outpostGlass(
        context,
        radius: 15,
        edge: tint.withValues(alpha: .42),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: tint.withValues(alpha: .15),
              border: Border.all(color: tint.withValues(alpha: .55)),
            ),
            child: artwork == null
                ? Icon(icon, size: 19, color: tint)
                : ClipOval(child: artwork),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GameType.text(14.5, weight: 780),
                ),
                const SizedBox(height: 2),
                Text(
                  '$dateLabel · Balance ${compactNumber(row.after)}',
                  style: GameType.text(12, color: OutpostColors.mist),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const EcoCoinEmblem(size: 14),
              const SizedBox(width: 4),
              Text(
                '${positive ? '+' : ''}${compactNumber(row.amount)}',
                style: GameType.text(15, color: tint, weight: 840),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
