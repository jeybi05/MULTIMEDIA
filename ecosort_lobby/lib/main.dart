import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/campaign_sync.dart';
import 'data/local_sorting_progress.dart';
import 'data/player_identity_gateway.dart';
import 'economy/eco_gateway.dart';
import 'economy/progress_rewards_gateway.dart';
import 'expedition/expedition_app.dart';
import 'expedition/local_expedition.dart';
import 'expedition/player_presence.dart';
import 'expedition/auth_repository.dart';
import 'expedition/supabase_auth_repository.dart';
import 'settings/data/local_settings_repository.dart';
import 'settings/services/settings_controller.dart';

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  await configureMobileSupabase();
  final auth = mobileSupabase?.auth;
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  const newPlayer = bool.fromEnvironment('ECOSORT_NEW_PLAYER');
  final settings = SettingsController(
    LocalSettingsRepository(const AndroidSettingsStorage()),
  );
  binding.deferFirstFrame();
  final app = ExpeditionApp(
    releaseFirstFrame: binding.allowFirstFrame,
    settings: settings,
    auth: switch (mobileSupabase) {
      final client? => SupabaseAuthRepository(
        client,
        rememberedSession: mobileRememberedSession,
      ),
      null => const UnavailableAuthRepository(),
    },
    controller: ExpeditionController(
      storage: const AndroidExpeditionStorage(
        newPlayer ? 'new-player' : 'standard',
      ),
      campaignStorage: AndroidSortingProgressStorage.new,
      accountStorage: (id) => AndroidExpeditionStorage('account-$id'),
      identityGateway: switch (mobileSupabase) {
        final client? => PlayerIdentityGateway(client),
        null => null,
      },
      campaignGateway: switch (mobileSupabase) {
        final client? => SupabaseCampaignGateway(client),
        null => null,
      },
      ecoGateway: switch (mobileSupabase) {
        final client? => SupabaseEcoGateway(client),
        null => null,
      },
      progressRewardsGateway: switch (mobileSupabase) {
        final client? => SupabaseProgressRewardsGateway(client),
        null => null,
      },
      signOutAccount: signOutMobileAccount,
      recordOnboarding: recordMobileOnboarding,
      authenticatedAccount: auth == null ? null : () => auth.currentUser?.id,
      authChanges: auth?.onAuthStateChange.map(
        (state) => state.session?.user.id,
      ),
      loadSettings: () async {
        await settings.load();
        if (settings.lastError case final String error) {
          throw StateError(error);
        }
      },
      flushSettings: settings.flushPending,
      legacyId: newPlayer ? 'new-player' : 'demo-player',
      guestPrefix: newPlayer ? 'guest-n-' : 'guest-d-',
    ),
  );
  final client = mobileSupabase;
  runApp(client == null ? app : PlayerPresence(client: client, child: app));
}
