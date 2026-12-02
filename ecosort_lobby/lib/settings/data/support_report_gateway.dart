import 'dart:async';
import 'dart:math';

import 'package:supabase/supabase.dart';

import '../../models/lobby_data.dart';

enum SupportReportKind { feedback, bug }

enum SupportReportFailure {
  signInRequired,
  invalidReport,
  limitReached,
  unavailable,
  unconfirmed,
}

final class SupportReportException implements Exception {
  const SupportReportException(this.failure);

  final SupportReportFailure failure;
}

final class SupportReport {
  SupportReport({
    required this.kind,
    required this.subject,
    required this.details,
    this.game,
    this.version,
  }) : requestId = newSupportRequestId();

  final SupportReportKind kind;
  final String subject;
  final String details;
  final GameMode? game;
  final String? version;
  final String requestId;
}

String newSupportRequestId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

final class SupportReportGateway {
  const SupportReportGateway(this.client);

  final SupabaseClient client;

  String? get currentPlayer => client.auth.currentSession?.user.id;

  Stream<String?> get playerChanges => client.auth.onAuthStateChange
      .map((event) => event.session?.user.id)
      .distinct();

  Future<Map<String, dynamic>> conversations(
    String playerId,
    int offset,
  ) async => (await _conversationCall(playerId, 'ecosort_support_my_reports', {
    'page_offset': offset,
  })) as Map<String, dynamic>;

  Future<Map<String, dynamic>> conversation(
    String playerId,
    String reportId, {
    int? before,
  }) async => (await _conversationCall(playerId, 'ecosort_support_thread', {
    'report_id': reportId,
    'before_message': before,
  })) as Map<String, dynamic>;

  Future<void> reply(
    String playerId,
    String reportId,
    String requestKey,
    String message,
  ) async {
    await _conversationCall(playerId, 'ecosort_support_reply', {
      'report_id': reportId,
      'request_key': requestKey,
      'message': message,
    });
  }

  Future<Object?> _conversationCall(
    String playerId,
    String rpc,
    Map<String, Object?> arguments,
  ) async {
    if (currentPlayer != playerId) {
      throw const SupportReportException(SupportReportFailure.signInRequired);
    }
    final result = await client
        .rpc(rpc, params: arguments)
        .timeout(const Duration(seconds: 15));
    if (currentPlayer != playerId) {
      throw const SupportReportException(SupportReportFailure.signInRequired);
    }
    return result;
  }

  Future<String> send(String playerId, SupportReport report) async {
    if (currentPlayer != playerId) {
      throw const SupportReportException(SupportReportFailure.signInRequired);
    }
    final Object? response;
    try {
      response = await client
          .rpc(
            'ecosort_support_submit',
            params: {
              'expected_player': playerId,
              'request_key': report.requestId,
              'report_kind': report.kind.name,
              'subject': report.subject.trim(),
              'description': report.details.trim(),
              'game_mode': report.game?.name,
              'version_label': report.version?.trim(),
            },
          )
          .timeout(const Duration(seconds: 15));
    } on PostgrestException catch (error) {
      throw SupportReportException(switch (error.code) {
        '42501' ||
        'PGRST301' ||
        'PGRST303' => SupportReportFailure.signInRequired,
        '22023' || '23505' => SupportReportFailure.invalidReport,
        '54000' => SupportReportFailure.limitReached,
        'PGRST202' => SupportReportFailure.unavailable,
        _ => SupportReportFailure.unconfirmed,
      });
    } on Exception {
      throw const SupportReportException(SupportReportFailure.unconfirmed);
    }
    if (currentPlayer != playerId) {
      throw const SupportReportException(SupportReportFailure.signInRequired);
    }
    if (response is! String || response.isEmpty) {
      throw const SupportReportException(SupportReportFailure.unconfirmed);
    }
    return response;
  }
}
