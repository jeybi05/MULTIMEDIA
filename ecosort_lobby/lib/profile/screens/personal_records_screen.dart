import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../models/profile_models.dart';
import '../widgets/profile_widgets.dart';

class PersonalRecordsScreen extends StatelessWidget {
  const PersonalRecordsScreen({
    required this.records,
    required this.onInspectEntry,
    this.error,
    this.onRefresh,
    super.key,
  });

  final List<PersonalRecordItem> records;
  final ValueChanged<GameHistoryEntry> onInspectEntry;
  final String? error;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OutpostColors.ink,
      appBar: outpostAppBar(
        context,
        title: 'Personal Records',
        actions: [
          if (onRefresh != null)
            IconButton(
              onPressed: onRefresh,
              tooltip: 'Refresh personal records',
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: OutpostBackdrop(
        child: SafeArea(
          top: false,
          child: records.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Container(
                      decoration: profileCardDecoration(),
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.emoji_events_outlined,
                            size: 36,
                            color: GameColors.gold,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            error == null
                                ? 'No eligible records yet'
                                : 'Personal records unavailable',
                            style: GameType.text(16, weight: 760),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            error ?? 'Complete eligible campaign missions to set personal records.',
                            textAlign: TextAlign.center,
                            style: GameType.text(13.5, color: GameColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  itemCount: records.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, index) {
                    final record = records[index];
                    final tint = GameColors.forMode(record.mode);
                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(15),
                        onTap: () => onInspectEntry(record.entry),
                        child: Ink(
                          decoration: profileCardDecoration(
                            edge: tint.withValues(alpha: 0.45),
                          ),
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: GameColors.gold.withValues(
                                    alpha: 0.14,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: GameColors.gold.withValues(
                                      alpha: 0.45,
                                    ),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.emoji_events_rounded,
                                  color: GameColors.gold,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      record.title.toUpperCase(),
                                      style: outpostLabel(10.5, color: tint),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      record.value,
                                      style: GameType.text(
                                        20,
                                        weight: 840,
                                        color: GameColors.gold,
                                      ),
                                    ),
                                    Text(
                                      '${modeLabel(record.mode)} · ${record.missionTitle}',
                                      style: GameType.text(
                                        12.5,
                                        color: GameColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: GameColors.muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
