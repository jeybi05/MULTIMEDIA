import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/lobby_data.dart';
import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../data/support_report_gateway.dart';
import '../widgets/settings_widgets.dart';
import 'support_conversations_screen.dart';

extension SupportReportPresentation on SupportReportKind {
  String get title => switch (this) {
    SupportReportKind.feedback => 'Send Feedback',
    SupportReportKind.bug => 'Report a Bug',
  };

  Color get accent => switch (this) {
    SupportReportKind.feedback => GameColors.mint,
    SupportReportKind.bug => GameColors.orange,
  };

  IconData get icon => switch (this) {
    SupportReportKind.feedback => Icons.forum_outlined,
    SupportReportKind.bug => Icons.bug_report_outlined,
  };
}

class SupportReportScreen extends StatelessWidget {
  const SupportReportScreen({
    required this.kind,
    required this.gateway,
    required this.playerId,
    super.key,
  });

  final SupportReportKind kind;
  final SupportReportGateway? gateway;
  final String? playerId;

  Widget _body(BuildContext context) {
    final support = gateway;
    final player = playerId;
    if (support == null) {
      return const OutpostFrame(
        child: Text('Online support is unavailable in this build.'),
      );
    }
    const signInNotice = OutpostFrame(
      child: Text(
        'Sign in to your EcoSort player account in the app to send a report.',
      ),
    );
    if (player == null) return signInNotice;
    return StreamBuilder<String?>(
      stream: support.playerChanges,
      initialData: support.currentPlayer,
      builder: (_, snapshot) => snapshot.data == player
          ? _SupportReportForm(kind: kind, gateway: support, playerId: player)
          : signInNotice,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: OutpostColors.ink,
    body: OutpostBackdrop(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            SettingsHeroBanner(
              eyebrow: 'HELP & SUPPORT',
              title: kind.title,
              subtitle: switch (kind) {
                SupportReportKind.feedback =>
                  'Share ideas for improving EcoSort.',
                SupportReportKind.bug =>
                  'Tell us what happened and how to reproduce it.',
              },
              asset: 'assets/art/stations/quiz.webp',
              accent: kind.accent,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(height: 14),
            _body(context),
          ],
        ),
      ),
    ),
  );
}

class _SupportReportForm extends StatefulWidget {
  const _SupportReportForm({
    required this.kind,
    required this.gateway,
    required this.playerId,
  });

  final SupportReportKind kind;
  final SupportReportGateway gateway;
  final String playerId;

  @override
  State<_SupportReportForm> createState() => _SupportReportFormState();
}

class _SupportReportFormState extends State<_SupportReportForm> {
  final _form = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _details = TextEditingController();
  final _version = TextEditingController();
  GameMode? _game;
  bool _sending = false;
  String? _reference;
  SupportReport? _pending;
  SupportReportFailure? _error;

  @override
  void dispose() {
    _subject.dispose();
    _details.dispose();
    _version.dispose();
    super.dispose();
  }

  String? _length(String? value, int min, int max) {
    final length = (value ?? '').trim().runes.length;
    return length >= min && length <= max
        ? null
        : 'Enter $min–$max characters.';
  }

  Future<void> _send() async {
    if (_sending || (_pending == null && !_form.currentState!.validate())) {
      return;
    }
    FocusScope.of(context).unfocus();
    final report =
        _pending ??
        SupportReport(
          kind: widget.kind,
          subject: _subject.text,
          details: _details.text,
          game: _game,
          version: _version.text.trim().isEmpty ? null : _version.text,
        );
    setState(() {
      _pending = report;
      _error = null;
      _sending = true;
    });
    try {
      final reference = await widget.gateway.send(widget.playerId, report);
      if (mounted) {
        setState(() {
          _reference = reference;
          _pending = null;
        });
      }
    } on SupportReportException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.failure;
          if (error.failure != SupportReportFailure.unconfirmed) {
            _pending = null;
          }
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_reference case final reference?) {
      return OutpostFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text(
              'Report sent',
              style: GameType.text(20, weight: 750, color: GameColors.mint),
            ),
            const Text(
              'EcoSort support received your report. Keep this reference for follow-up.',
            ),
            SelectableText(reference, key: const ValueKey('support-reference')),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => SupportConversationScreen(
                    gateway: widget.gateway,
                    playerId: widget.playerId,
                    reportId: reference,
                  ),
                ),
              ),
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text('Open conversation'),
            ),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: reference));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Report reference copied.')),
                  );
                }
              },
              icon: const Icon(Icons.copy_outlined),
              label: const Text('Copy reference'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    }
    final editable = !_sending && _pending == null;
    return PopScope(
      canPop: !_sending,
      child: OutpostFrame(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              const Text(
                'Your report goes to EcoSort support. Leave out passwords and personal information.',
              ),
              TextFormField(
                key: const ValueKey('support-subject'),
                controller: _subject,
                enabled: editable,
                maxLength: 100,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Subject',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => _length(value, 5, 100),
              ),
              TextFormField(
                key: const ValueKey('support-details'),
                controller: _details,
                enabled: editable,
                minLines: 4,
                maxLines: 7,
                maxLength: 2000,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: widget.kind == SupportReportKind.bug
                      ? 'What happened?'
                      : 'Your feedback',
                  hintText: widget.kind == SupportReportKind.bug
                      ? 'Include the level and steps, if known.'
                      : null,
                  alignLabelWithHint: true,
                  border: const OutlineInputBorder(),
                ),
                validator: (value) => _length(value, 15, 2000),
              ),
              DropdownButtonFormField<GameMode>(
                key: const ValueKey('support-game'),
                initialValue: _game,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Game (optional)',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(child: Text('General')),
                  DropdownMenuItem(
                    value: GameMode.catcher,
                    child: Text('Waste Catcher'),
                  ),
                  DropdownMenuItem(
                    value: GameMode.maze,
                    child: Text('Living Maze'),
                  ),
                  DropdownMenuItem(
                    value: GameMode.quiz,
                    child: Text('Eco Quiz'),
                  ),
                ],
                onChanged: editable
                    ? (mode) => setState(() => _game = mode)
                    : null,
              ),
              if (widget.kind == SupportReportKind.bug)
                TextFormField(
                  controller: _version,
                  enabled: editable,
                  maxLength: 40,
                  decoration: const InputDecoration(
                    labelText: 'App version (optional)',
                    border: OutlineInputBorder(),
                  ),
                ),
              if (_error case final failure?)
                Semantics(
                  liveRegion: true,
                  child: Text(switch (failure) {
                    SupportReportFailure.signInRequired => 'Sign in again with your EcoSort player account to send this report.',
                    SupportReportFailure.invalidReport =>
                      'Check your report fields and try again.',
                    SupportReportFailure.limitReached =>
                      'You reached the hourly report limit. Try again later.',
                    SupportReportFailure.unavailable =>
                      'Online support is currently unavailable.',
                    SupportReportFailure.unconfirmed => 'Could not confirm delivery. Check your connection and retry this same report.',
                  }, style: GameType.text(14, color: GameColors.orange)),
                ),
              if (_sending) const LinearProgressIndicator(),
              FilledButton.icon(
                onPressed: _sending ? null : _send,
                icon: const Icon(Icons.send_outlined),
                label: Text(
                  _sending
                      ? 'Sending…'
                      : _pending == null
                      ? 'Send report'
                      : 'Retry submission',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
