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
  Future<Map<String, dynamic>> read(String player) async =>
      await client
              .rpc('ecosort_eco_state', params: {'expected_player': player})
              .timeout(const Duration(seconds: 10))
          as Map<String, dynamic>;

  @override
  Future<String> buy(String player, String item, int price) async {
    final result =
        await client
                .rpc(
                  'ecosort_eco_buy',
                  params: {
                    'expected_player': player,
                    'cosmetic_id': item,
                    'expected_price': price,
                  },
                )
                .timeout(const Duration(seconds: 10))
            as Map<String, dynamic>;
    return result['status'] as String;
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
