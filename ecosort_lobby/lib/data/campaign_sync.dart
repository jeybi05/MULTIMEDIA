import 'dart:async';

import 'package:supabase/supabase.dart';

import 'local_sorting_progress.dart';

typedef CampaignPage = ({int cursor, List<SortingReceipt> receipts});

abstract interface class CampaignGateway {
  Future<SortingReceipt> submit(String playerId, SortingReceipt receipt);
  Future<CampaignPage> read(String playerId, int after);
}

final class SupabaseCampaignGateway implements CampaignGateway {
  const SupabaseCampaignGateway(this.client);

  final SupabaseClient client;
  static const _timeout = Duration(seconds: 12);

  @override
  Future<SortingReceipt> submit(String playerId, SortingReceipt receipt) async {
    final result = await client
        .rpc(
          'ecosort_campaign_submit',
          params: {
            'expected_player': playerId,
            'submission': {
              ...receipt.toJson(),
              'at': receipt.at.toUtc().toIso8601String(),
            },
          },
        )
        .timeout(_timeout);
    return SortingReceipt.fromJson(result as Map<String, dynamic>);
  }

  @override
  Future<CampaignPage> read(String playerId, int after) async {
    final result =
        await client
                .rpc(
                  'ecosort_campaign_read',
                  params: {'expected_player': playerId, 'after_cursor': after},
                )
                .timeout(_timeout)
            as Map<String, dynamic>;
    return (
      cursor: result['cursor'] as int,
      receipts: (result['receipts'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(SortingReceipt.fromJson)
          .toList(),
    );
  }
}

Future<bool> syncCampaignRecords(
  CampaignGateway gateway,
  LocalSortingProgress progress,
  String playerId, {
  required bool Function() isActive,
  void Function()? onUnavailable,
}) async {
  var changed = false;
  try {
    final state = await progress.campaignSyncState();
    var cursor = state.cursor;
    // Pull first so a fresh device can recover its existing campaign.
    while (isActive()) {
      final page = await gateway.read(playerId, cursor);
      if (!isActive() || page.receipts.isEmpty) break;
      if (page.cursor <= cursor) {
        throw const FormatException('Invalid campaign cursor.');
      }
      await progress.applyCampaignSync(page.receipts, cursor: page.cursor);
      changed = true;
      cursor = page.cursor;
    }
    final queue = await progress.campaignSyncState();
    for (final receipt in queue.pending) {
      if (!isActive()) break;
      final retryAt = queue.delivery[receipt.id]?.retryAt;
      if (retryAt != null && progress.now().isBefore(retryAt)) continue;
      try {
        final accepted = await gateway.submit(playerId, receipt);
        if (!isActive()) break;
        if (accepted.id != receipt.id) {
          throw const FormatException('Invalid campaign receipt.');
        }
        await progress.applyCampaignSync([accepted]);
        changed = true;
      } on PostgrestException catch (error) {
        if (!isActive()) break;
        if (error.code == '22023' &&
            error.message == 'Campaign prerequisite incomplete') {
          await progress.deferCampaignSession(receipt.id);
          changed = true;
          continue;
        }
        if (error.code != '22023' && error.code != '23505') rethrow;
        await progress.deferCampaignSession(
          receipt.id,
          rejection: error.code == '23505'
              ? 'identifier-conflict'
              : 'incompatible-evidence',
        );
        changed = true;
      } on TimeoutException {
        if (isActive()) await progress.deferCampaignSession(receipt.id);
        rethrow;
      }
    }
  } on Exception {
    if (isActive()) onUnavailable?.call();
  } on TypeError {
    if (isActive()) onUnavailable?.call();
  }
  return changed;
}
