import 'package:ecosort_cosmetics/ecosort_cosmetics.dart';
import 'package:supabase/supabase.dart';

abstract interface class EcoGateway {
  Future<Map<String, dynamic>> read(String player);
  Future<String> buy(String player, String item, int price);
  Future<String> equip(String player, String slot, String? item);
  String artworkUrl(String object);
}

final class SupabaseEcoGateway implements EcoGateway {
  const SupabaseEcoGateway(this.client);
  final SupabaseClient client;

  @override
  Future<Map<String, dynamic>> read(String player) =>
      _catalogRpc('ecosort_eco_state', {'expected_player': player});

  @override
  Future<String> buy(String player, String item, int price) async {
    final result = await _catalogRpc('ecosort_eco_buy', {
      'expected_player': player,
      'cosmetic_id': item,
      'expected_price': price,
    });
    return result['status'] as String;
  }

  Future<Map<String, dynamic>> _catalogRpc(
    String legacy,
    Map<String, Object> params,
  ) async {
    try {
      return await client
              .rpc(
                '${legacy}_v2',
                params: {
                  ...params,
                  'capabilities': androidCosmeticSourceCapabilities.renderers
                      .toList(),
                },
              )
              .timeout(const Duration(seconds: 10))
          as Map<String, dynamic>;
    } on PostgrestException catch (error) {
      if (error.code != 'PGRST202') rethrow;
      return await client
              .rpc(legacy, params: params)
              .timeout(const Duration(seconds: 10))
          as Map<String, dynamic>;
    }
  }

  @override
  Future<String> equip(String player, String slot, String? item) async =>
      await client
              .rpc(
                'ecosort_eco_equip',
                params: {
                  'expected_player': player,
                  'equipment_slot': slot,
                  'cosmetic_id': item,
                },
              )
              .timeout(const Duration(seconds: 10))
          as String;

  @override
  String artworkUrl(String object) =>
      client.storage.from('eco-shop-art').getPublicUrl(object);
}
