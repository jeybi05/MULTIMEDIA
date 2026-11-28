part of '../../main.dart';

class _PlayerProfilePage extends StatefulWidget {
  const _PlayerProfilePage({
    required this.player,
    required this.service,
    required this.demoSessions,
    required this.demoActivity,
    required this.initialAction,
    required this.onChanged,
  });

  final _Player player;
  final _PlayerService? service;
  final List<_GameSession> demoSessions;
  final List<_PlayerRecord> demoActivity;
  final _PlayerAction? initialAction;
  final ValueChanged<_Player?> onChanged;

  @override
  State<_PlayerProfilePage> createState() => _PlayerProfilePageState();
}

class _PlayerProfilePageState extends State<_PlayerProfilePage> {
  late _Player _player = widget.player;
  late Future<_PlayerProfile?>? _profile = widget.service?.profile(_player.id);
  late _PlayerAction? _initialAction = widget.initialAction;
  _PlayerTab _tab = _PlayerTab.overview;
  bool _flaggedOnly = false;
  bool _submitting = false;

  void _offerInitialAction(_Player player) {
    final action = _initialAction;
    if (action == null) return;
    _initialAction = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_playerActionsFor(player).contains(action) &&
          _playerCan(player, action, demo: widget.service == null)) {
        _openAction(player, action);
      } else {
        _notify('This action is unavailable for the current account.');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _adminRail,
        foregroundColor: _adminRailText,
        title: const Text('Player Profile'),
      ),
      body: FutureBuilder<_PlayerProfile?>(
        future: _profile,
        builder: (context, result) {
          final ready = result.connectionState == ConnectionState.done;
          final data = ready ? result.data : null;
          final player = data?.player ?? _player;
          final serviceLoaded = widget.service == null || data != null;
          if (serviceLoaded) _offerInitialAction(player);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1160),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: [
                    _profileIdentity(player),
                    if (_submitting ||
                        result.connectionState == ConnectionState.waiting)
                      const LinearProgressIndicator(
                        semanticsLabel: 'Loading player profile',
                      ),
                    if (widget.service != null && ready && data == null)
                      _card(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Player details are unavailable.'),
                            TextButton(
                              onPressed: () => setState(
                                () => _profile = widget.service!.profile(
                                  _player.id,
                                ),
                              ),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    _actionPanel(player, serviceLoaded),
                    _profileWorkspace(player, data),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _profileIdentity(_Player player) {
    return _PlayerBanner(
      child: Row(
        children: [
          _PlayerAvatar(player: player, radius: 30),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Text(
                  player.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${player.username} · ${player.id}',
                  style: const TextStyle(color: _adminRailText),
                ),
                _PlayerStatusLabel(status: player.status),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileWorkspace(_Player player, _PlayerProfile? data) {
    final details = _card(_tabContent(player, data));
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 720) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              _PlayerSurface(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  child: Row(
                    spacing: 12,
                    children: [
                      const Icon(
                        Icons.dashboard_customize_outlined,
                        color: _adminRailSelected,
                        size: 19,
                      ),
                      Expanded(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<_PlayerTab>(
                            key: const ValueKey('player-profile-section'),
                            value: _tab,
                            isExpanded: true,
                            items: [
                              for (final tab in _PlayerTab.values)
                                DropdownMenuItem(
                                  value: tab,
                                  child: Text(tab.label),
                                ),
                            ],
                            onChanged: (tab) {
                              if (tab != null) _selectProfileTab(tab);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              details,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 14,
          children: [
            SizedBox(width: 224, child: _profileNavigation()),
            Expanded(child: details),
          ],
        );
      },
    );
  }

  Widget _profileNavigation() {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(8, 2, 8, 8),
            child: Text(
              'Profile sections',
              style: TextStyle(
                color: _adminRail,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          for (final tab in _PlayerTab.values)
            Semantics(
              selected: tab == _tab,
              child: Material(
                color: tab == _tab ? _expeditionMint : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  key: ValueKey('player-tab-${tab.name}'),
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _selectProfileTab(tab),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    child: Row(
                      spacing: 9,
                      children: [
                        Icon(
                          tab.icon,
                          size: 17,
                          color: tab == _tab ? _adminRailSelected : _muted,
                        ),
                        Expanded(
                          child: Text(
                            tab.label,
                            style: TextStyle(
                              color: tab == _tab
                                  ? _adminRailSelected
                                  : _adminRail,
                              fontWeight: tab == _tab
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _selectProfileTab(_PlayerTab tab) {
    setState(() {
      _tab = tab;
      _flaggedOnly = false;
    });
  }

  Widget _actionPanel(_Player player, bool serviceLoaded) {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          const Text(
            'Administrative actions',
            style: TextStyle(
              color: _adminRail,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          if (widget.service == null)
            const Text(
              'Demo edits and account status changes stay in this console session.',
              style: TextStyle(color: _muted),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final action in _playerActionsFor(player))
                OutlinedButton.icon(
                  key: ValueKey('player-action-${action.name}'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _adminRailSelected,
                    disabledForegroundColor: _muted,
                    backgroundColor:
                        action == _PlayerAction.editProfile &&
                            serviceLoaded &&
                            _playerCan(
                              player,
                              action,
                              demo: widget.service == null,
                            )
                        ? _expeditionMint
                        : null,
                    side: const BorderSide(color: _border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  onPressed:
                      serviceLoaded &&
                          !_submitting &&
                          _playerCan(
                            player,
                            action,
                            demo: widget.service == null,
                          )
                      ? () => _openAction(player, action)
                      : null,
                  icon: Icon(action.icon, size: 17),
                  label: Text(action.label),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tabContent(_Player player, _PlayerProfile? data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(
          _flaggedOnly ? 'Suspicious Sessions' : _tab.label,
          style: const TextStyle(
            color: _adminRail,
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
        if (_tab.description.isNotEmpty && !_flaggedOnly)
          Text(_tab.description, style: const TextStyle(color: _muted)),
        if (_tab == _PlayerTab.overview)
          _profileFacts([
            ('Full Name', player.name),
            ('Username', player.username),
            ('Player ID', player.id),
            ('Email', player.email),
            ('Account Status', player.status.label),
            ('Registered', player.registered),
            (
              'Last Active',
              player.lastActive == null
                  ? null
                  : _playerDate(context, player.lastActive),
            ),
          ])
        else ...[
          if (_tab == _PlayerTab.progression)
            _profileFacts([
              ('Player Level', player.level),
              ('Rank', player.rank),
              ('XP', player.xp),
              ('Stars', player.stars),
            ]),
          if (_tab == _PlayerTab.wallet)
            _profileFacts([('Current EcoCoins Balance', player.ecoCoins)]),
          ..._sectionRows(data),
        ],
      ],
    );
  }

  Widget _profileFacts(List<(String, Object?)> facts) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = switch (constraints.maxWidth) {
          >= 725 => 3,
          >= 460 => 2,
          _ => 1,
        };
        const spacing = 10.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final (label, value) in facts)
              Container(
                width: width,
                constraints: const BoxConstraints(minHeight: 66),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _background,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 5,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      value?.toString() ?? '—',
                      style: const TextStyle(
                        color: _adminRail,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  List<Widget> _sectionRows(_PlayerProfile? data) {
    final records = widget.service == null
        ? _demoRecords(_tab)
        : data?.sections[_tab];
    if (records == null) {
      return [
        const Text(
          'Records for this section are unavailable.',
          style: TextStyle(color: _muted),
        ),
      ];
    }
    final visible = _flaggedOnly
        ? records.where((record) => record.flagged).toList()
        : records;
    if (visible.isEmpty) {
      return [
        Text(
          _flaggedOnly
              ? 'No suspicious sessions were returned.'
              : 'No records in this section.',
          style: const TextStyle(color: _muted),
        ),
      ];
    }
    return [
      for (final record in visible)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _background,
            border: Border.all(color: _border),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(
                record.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _adminRail,
                ),
              ),
              if (record.flagged)
                const Text(
                  'Flagged for review',
                  style: TextStyle(
                    color: Color(0xFF774B00),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              for (final entry in record.fields.entries)
                _info(entry.key, entry.value),
            ],
          ),
        ),
    ];
  }

  List<_PlayerRecord>? _demoRecords(_PlayerTab tab) {
    return switch (tab) {
      _PlayerTab.gameHistory => [
        for (final session in widget.demoSessions)
          (
            title: '${session.mode} · ${session.submitted}',
            fields: {
              'Score': session.score,
              'Accuracy': '${session.accuracy}%',
              'Duration': session.duration,
              'Result': null,
            },
            flagged: false,
          ),
      ],
      _PlayerTab.performance => [
        (
          title: 'Demo performance',
          fields: {
            'Games Played': _player.gamesPlayed,
            'Best Score': _player.bestScore,
            'Streak': _player.streakDays == null
                ? null
                : '${_player.streakDays} days',
          },
          flagged: false,
        ),
      ],
      _PlayerTab.accountActivity => widget.demoActivity,
      _ => null,
    };
  }

  Widget _info(String label, Object? value) {
    final text = switch (value) {
      null => '—',
      List<Object?> entries => entries.join(', '),
      _ => value.toString(),
    };
    return _PlayerDetailLine(label: label, value: text);
  }

  Widget _card(Widget child) => _PlayerSurface(
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );

  Future<void> _openAction(_Player player, _PlayerAction action) async {
    if (_submitting) return;
    if (action == _PlayerAction.reviewSessions) {
      setState(() {
        _tab = _PlayerTab.gameHistory;
        _flaggedOnly = true;
      });
      return;
    }
    final values = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => _PlayerActionDialog(action: action, player: player),
    );
    if (!mounted || values == null || _submitting) return;

    final service = widget.service;
    if (service == null) {
      final updated = switch (action) {
        _PlayerAction.editProfile => player.copyWith(
          name: values['fullName'],
          username: values['username'],
          email: values['email'],
        ),
        _PlayerAction.suspend => player.copyWith(
          status: _PlayerStatus.suspended,
        ),
        _PlayerAction.reactivate => player.copyWith(
          status: _PlayerStatus.active,
        ),
        _ => player,
      };
      setState(() {
        _player = updated;
        widget.demoActivity.insert(0, (
          title: action.label,
          fields: {
            'When': _playerDate(context, DateTime.now()),
            'Reason': ?values['reason'],
          },
          flagged: false,
        ));
      });
      widget.onChanged(updated);
      _notify('Demo player updated.');
      return;
    }

    final notifyRoster = widget.onChanged;
    setState(() => _submitting = true);
    final accepted = await service.submit(player.id, action, values);
    if (accepted) notifyRoster(null);
    if (!mounted) return;
    setState(() {
      _submitting = false;
      if (accepted) {
        _player = player;
        _profile = service.profile(player.id);
      }
    });
    _notify(
      accepted
          ? switch (action) {
              _PlayerAction.recoverPassword =>
                'Password recovery request accepted.',
              _PlayerAction.requestCorrection =>
                'Correction request submitted for review.',
              _ => 'Player account updated.',
            }
          : 'The player service declined the request or could not be reached.',
    );
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _PlayerActionDialog extends StatefulWidget {
  const _PlayerActionDialog({required this.action, required this.player});

  final _PlayerAction action;
  final _Player player;

  @override
  State<_PlayerActionDialog> createState() => _PlayerActionDialogState();
}

class _PlayerActionDialogState extends State<_PlayerActionDialog> {
  final _form = GlobalKey<FormState>();
  late final Map<String, String> _fields = switch (widget.action) {
    _PlayerAction.editProfile => {
      'fullName': widget.player.name,
      'username': widget.player.username,
      'email': widget.player.email,
    },
    _PlayerAction.requestCorrection => {'area': 'Scores'},
    _ => {},
  };

  @override
  Widget build(BuildContext context) {
    final action = widget.action;
    final editing = action == _PlayerAction.editProfile;
    final correction = action == _PlayerAction.requestCorrection;
    final recovery = action == _PlayerAction.recoverPassword;
    return AlertDialog(
      title: Text(action.label),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                if (editing) ...[
                  _field('fullName', 'Full Name'),
                  _field('username', 'Username'),
                  _field('email', 'Email'),
                ] else if (recovery)
                  const Text(
                    'Send a password recovery request to the account service for this player.',
                  )
                else ...[
                  if (correction) ...[
                    const Text(
                      'Submit a documented request for review. Progression and wallet values are updated through the correction process.',
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: _fields['area'],
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Correction area',
                      ),
                      items: [
                        for (final area in [
                          'Scores',
                          'XP',
                          'Stars',
                          'EcoCoins',
                        ])
                          DropdownMenuItem(value: area, child: Text(area)),
                      ],
                      onChanged: (value) {
                        if (value != null) _fields['area'] = value;
                      },
                    ),
                    _field('reference', 'Ticket or evidence reference'),
                  ],
                  _field('reason', 'Reason', multiline: true),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_form.currentState!.validate()) {
              Navigator.of(context).pop(_fields);
            }
          },
          child: Text(
            editing
                ? 'Save changes'
                : correction
                ? 'Submit request'
                : 'Confirm',
          ),
        ),
      ],
    );
  }

  Widget _field(String name, String label, {bool multiline = false}) {
    return TextFormField(
      key: ValueKey('player-form-$name'),
      initialValue: _fields[name],
      keyboardType: name == 'email'
          ? TextInputType.emailAddress
          : multiline
          ? TextInputType.multiline
          : TextInputType.text,
      decoration: InputDecoration(labelText: label),
      minLines: multiline ? 2 : 1,
      maxLines: multiline ? 4 : 1,
      onChanged: (value) => _fields[name] = value.trim(),
      validator: (raw) {
        final value = raw?.trim() ?? '';
        if (value.isEmpty) return 'This field is required.';
        if (name == 'email' &&
            !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
          return 'Enter a valid email address.';
        }
        return null;
      },
    );
  }
}

class _PlayerDetailLine extends StatelessWidget {
  const _PlayerDetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: _muted, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(flex: 2, child: Text(value)),
      ],
    );
  }
}
