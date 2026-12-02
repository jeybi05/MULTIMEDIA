import 'package:supabase/supabase.dart';

typedef PlayerIdentity = ({
  String? displayName,
  String? avatarId,
  String? username,
  int revision,
  bool guideFinished,
});

final class PlayerIdentityGateway {
  const PlayerIdentityGateway(this.client);

  final SupabaseClient client;

  Future<PlayerIdentity> read(String playerId) =>
      _request('ecosort_player_identity', {'expected_player': playerId});

  Future<PlayerIdentity> save(
    String playerId, {
    required int revision,
    required String displayName,
    required String avatarId,
  }) => _request('ecosort_player_identity_save', {
    'expected_player': playerId,
    'expected_revision': revision,
    'display_name': displayName,
    'avatar_id': avatarId,
  });

  Future<PlayerIdentity> _request(
    String function,
    Map<String, dynamic> args,
  ) async {
    final response = await client
        .rpc(function, params: args)
        .timeout(const Duration(seconds: 5));
    if (response
        case {
          'displayName': final String? name,
          'avatarId': final String? avatar,
          'username': final String? username,
          'revision': final int revision,
        }
        when revision == 0
            ? name == null && avatar == null
            : revision > 0 && name != null && avatar != null) {
      return (
        displayName: name,
        avatarId: avatar,
        username: username,
        revision: revision,
        guideFinished: response['guideFinished'] == true,
      );
    }
    throw const FormatException('Invalid shared profile.');
  }
}
