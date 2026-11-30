import 'package:supabase/supabase.dart';

abstract interface class ProgressRewardsGateway {
  Future<Map<String, dynamic>> daily(String player);
  Future<Map<String, dynamic>> honors(String player);
  Future<String> claim(
    String player,
    String kind,
    String source,
    int revision, {
    String? day,
  });
  Future<void> feature(String player, String? id);
  Future<void> acknowledge(String player, List<String> ids);
}

final class SupabaseProgressRewardsGateway implements ProgressRewardsGateway {
  const SupabaseProgressRewardsGateway(this.client);
  final SupabaseClient client;

  Future<dynamic> _rpc(
    String suffix,
    String player, [
    Map<String, dynamic> args = const {},
  ]) => client
      .rpc('ecosort_$suffix', params: {'expected_player': player, ...args})
      .timeout(const Duration(seconds: 12));

  @override
  Future<Map<String, dynamic>> daily(String player) async =>
      await _rpc('daily_state', player) as Map<String, dynamic>;

  @override
  Future<Map<String, dynamic>> honors(String player) async =>
      await _rpc('honors_state', player) as Map<String, dynamic>;

  @override
  Future<String> claim(
    String player,
    String kind,
    String source,
    int revision, {
    String? day,
  }) async => await _rpc('progress_claim', player, {
    'reward_kind': kind,
    'source_id': source,
    'expected_revision': revision,
    'challenge_day': day,
  }) as String;

  @override
  Future<void> feature(String player, String? id) async {
    await _rpc('honors_feature', player, {'honor': id});
  }

  @override
  Future<void> acknowledge(String player, List<String> ids) async {
    await _rpc('honors_ack', player, {'honor_ids': ids});
  }
}
