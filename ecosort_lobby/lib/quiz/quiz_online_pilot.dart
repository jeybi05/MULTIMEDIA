import 'package:flutter/material.dart';
import 'package:supabase/supabase.dart';

import '../data/mock_waste_catalog.dart';
import '../expedition/expedition_scope.dart';
import '../expedition/supabase_auth_repository.dart';
import '../ui/outpost_style.dart';

const onlineQuizQuestionId = 'claim-source';
const _specimenQuestionId = 'visual-banana';

Future<void> openOnlineQuizPilot(BuildContext context) async {
  final client = mobileSupabase;
  if (client == null) return;
  final campaignAccount = ExpeditionScope.maybeOf(context)?.signedIn ?? false;
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      settings: const RouteSettings(name: '/quiz/online-pilot'),
      builder: (_) => OnlineQuizPilot(
        api: OnlineQuizApi(client),
        campaignAccount: campaignAccount,
      ),
    ),
  );
}

typedef OnlineQuestion = ({
  String attemptId,
  String prompt,
  String? itemId,
  Map<String, String> choices,
});
typedef OnlineGrade = ({bool correct, String explanation});

class OnlineQuizApi {
  const OnlineQuizApi(this.client);

  final SupabaseClient client;
  static const _timeout = Duration(seconds: 15);

  Future<void> signIn(String email, String password) async {
    final response = await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    if (response.session == null) {
      throw const AuthException('A session is required.');
    }
  }

  Future<void> signOut() => client.auth.signOut();

  Future<OnlineQuestion> start({
    String questionId = onlineQuizQuestionId,
  }) async {
    final visual = questionId == _specimenQuestionId;
    final data = await client
        .rpc('ecosort_quiz_start', params: {'question_id': questionId})
        .timeout(_timeout);
    if (data is! Map ||
        data['kind'] != (visual ? 'visual' : 'truth') ||
        data['questionId'] != questionId ||
        (visual && data['itemId'] is! String) ||
        data['attemptId'] is! String ||
        data['prompt'] is! String ||
        data['options'] is! List) {
      throw const FormatException('Unexpected online quiz question.');
    }
    final choices = <String, String>{};
    for (final option in data['options'] as List) {
      if (option is! Map ||
          option['id'] is! String ||
          option['label'] is! String) {
        throw const FormatException('Unexpected online quiz choices.');
      }
      choices[option['id'] as String] = option['label'] as String;
    }
    if (visual ? choices.length < 2 : choices.length != 2) {
      throw const FormatException('Unexpected number of choices.');
    }
    return (
      attemptId: data['attemptId'] as String,
      prompt: data['prompt'] as String,
      itemId: visual ? data['itemId'] as String : null,
      choices: choices,
    );
  }

  Future<OnlineGrade> submit(String attemptId, String answer) async {
    final data = await client
        .rpc(
          'ecosort_quiz_submit',
          params: {'attempt_id': attemptId, 'answer': answer},
        )
        .timeout(_timeout);
    if (data is! Map ||
        data['correct'] is! bool ||
        data['explanation'] is! String) {
      throw const FormatException('Unexpected online quiz feedback.');
    }
    return (
      correct: data['correct'] as bool,
      explanation: data['explanation'] as String,
    );
  }
}

class OnlineQuizPilot extends StatefulWidget {
  const OnlineQuizPilot({super.key, required this.api, this.campaignAccount = false});
  final OnlineQuizApi api;
  final bool campaignAccount;

  @override
  State<OnlineQuizPilot> createState() => _OnlineQuizPilotState();
}

class _OnlineQuizPilotState extends State<OnlineQuizPilot> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  late bool _signedIn = widget.api.client.auth.currentSession != null;
  bool _busy = false;
  String? _error;
  OnlineQuestion? _question;
  OnlineGrade? _grade;
  String? _answer;
  String _questionId = onlineQuizQuestionId;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() work, String fallback) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await work();
    } on AuthException {
      if (mounted) {
        setState(
          () => _error = 'Check your email and password, then try again.',
        );
      }
    } on PostgrestException catch (error) {
      if (mounted) {
        setState(
          () => _error = switch (error.code) {
            'P0002' when _question == null => 'This question is unavailable. Check that it is published in the Question Bank.',
            'P0002' => 'This attempt is no longer open. Start a new attempt and check the admin console for any previous submission.',
            _ => fallback,
          },
        );
      }
    } on Exception {
      if (mounted) setState(() => _error = fallback);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _login() async {
    final email = _email.text.trim();
    if (!email.contains('@') || _password.text.isEmpty) {
      setState(() => _error = 'Enter your test player email and password.');
      return;
    }
    await _run(() async {
      await widget.api.signIn(email, _password.text);
      if (!mounted) return;
      _password.clear();
      setState(() => _signedIn = true);
    }, 'Could not sign in. Check your connection and try again.');
  }

  Future<void> _start() => _run(() async {
    final question = await widget.api.start(questionId: _questionId);
    if (!mounted) return;
    setState(() {
      _question = question;
      _answer = null;
      _grade = null;
    });
  }, 'Could not load the online question. Try again.');

  Future<void> _submit(OnlineQuestion question, String answer) => _run(
    () async {
      final grade = await widget.api.submit(question.attemptId, answer);
      if (mounted) setState(() => _grade = grade);
    },
    'Could not confirm the submission. Retry this attempt before starting another.',
  );

  Future<void> _signOut() => _run(
    () async {
      await widget.api.signOut();
      if (!mounted) return;
      setState(() {
        _signedIn = false;
        _question = null;
        _answer = null;
        _grade = null;
      });
    },
    'Could not sign out. You can return to the quiz campaign to close this session.',
  );

  @override
  Widget build(BuildContext context) {
    final question = _question;
    final itemId = question?.itemId;
    final specimens = defaultWasteItemRepository.resolve([?itemId]);
    final specimen = specimens.firstOrNull;
    final answer = _answer;
    final grade = _grade;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: outpostAppBar(
          context,
          title: 'Online quiz pilot',
          actions: [
            if (_signedIn && !widget.campaignAccount)
              TextButton(
                onPressed: _busy ? null : _signOut,
                child: const Text('Sign out'),
              ),
          ],
        ),
        body: OutpostBackdrop(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: ListView(
                  padding: const EdgeInsets.all(18),
                  children: [
                    OutpostFrame(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 14,
                        children: [
                          const OutpostTitle('Live question', size: 30),
                          if (!_signedIn) ...[
                            const Text(
                              'Sign in with your EcoSort player account to answer one published question.',
                            ),
                            TextField(
                              controller: _email,
                              enabled: !_busy,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Player email',
                              ),
                            ),
                            TextField(
                              controller: _password,
                              enabled: !_busy,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'Password',
                              ),
                            ),
                            FilledButton(
                              onPressed: _busy ? null : _login,
                              child: const Text('Sign in'),
                            ),
                          ] else if (question == null) ...[
                            const Text(
                              'The server grades your answer and records it in the web Question Bank.',
                            ),
                            DropdownButtonFormField<String>(
                              initialValue: _questionId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Question',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: onlineQuizQuestionId,
                                  child: Text(
                                    'Waste segregation (True or False)',
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: _specimenQuestionId,
                                  child: Text(
                                    'Banana peel (Specimen classification)',
                                  ),
                                ),
                              ],
                              onChanged: _busy
                                  ? null
                                  : (id) {
                                      if (id != null) {
                                        setState(() => _questionId = id);
                                      }
                                    },
                            ),
                            FilledButton(
                              onPressed: _busy ? null : _start,
                              child: const Text('Start question'),
                            ),
                          ] else ...[
                            Text(
                              question.prompt,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            if (itemId != null)
                              if (specimen == null)
                                Text(itemId)
                              else
                                Image.asset(
                                  specimen.asset,
                                  height: 100,
                                  semanticLabel: specimen.name,
                                  errorBuilder: (_, _, _) =>
                                      Text(specimen.name),
                                ),
                            for (final choice in question.choices.entries)
                              ChoiceChip(
                                label: Text(choice.value),
                                selected: answer == choice.key,
                                onSelected: _busy || grade != null
                                    ? null
                                    : (_) =>
                                          setState(() => _answer = choice.key),
                              ),
                            if (grade == null)
                              FilledButton(
                                onPressed: _busy || answer == null
                                    ? null
                                    : () => _submit(question, answer),
                                child: const Text('Submit answer'),
                              )
                            else ...[
                              Text(
                                grade.correct ? 'Correct' : 'Incorrect',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(grade.explanation),
                              const Text(
                                'Attempt recorded in the web Question Bank.',
                              ),
                              FilledButton(
                                onPressed: _busy ? null : _start,
                                child: const Text('Try another attempt'),
                              ),
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => setState(() {
                                        _question = null;
                                        _answer = null;
                                        _grade = null;
                                      }),
                                child: const Text('Choose another question'),
                              ),
                            ],
                          ],
                          if (_error case final error?)
                            Text(
                              error,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          if (_busy)
                            const LinearProgressIndicator(
                              semanticsLabel: 'Contacting quiz server',
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
