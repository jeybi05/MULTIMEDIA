# Provisional remote authentication contract

The [Dart AuthRepository](lib/expedition/auth_repository.dart) makes remote capabilities visible and returns typed results for sign-in, registration, password recovery, session restore and refresh, sign-out, email verification, and guest linking. AuthRejected distinguishes validation, credential, availability, network, timeout, throttling, verification, disabled account, expired session, conflict, and unexpected failures.

Production uses UnavailableAuthRepository. Online email accounts, recovery email, guest linking, and sync await Phase 18. Phase 17A removed social authentication from the app and its contract. The app remains playable through the local guest session. The Remember me checkbox accompanies the typed request in memory only. Login and registration do not commit remote credentials or session tokens to local storage.

Future implementation details remain provisional. The service will need to define its verified identity and request policies, server-driven capabilities, reset acknowledgements that avoid address enumeration, and token handling. Guest linking needs explicit player confirmation and idempotent conflict resolution while preserving existing campaign, archive, reward, and profile records. The Phase 17 app defines no production network endpoints.

See [authentication integration](AUTHENTICATION_INTEGRATION.md) and [local sessions](SESSION_MIGRATION.md).
