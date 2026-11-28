import 'dart:async';

import 'package:flutter/material.dart';

import '../profile/models/profile_models.dart';
import 'expedition_ui.dart';
import 'local_expedition.dart';

class ExpeditionIdentitySetup extends StatefulWidget {
  const ExpeditionIdentitySetup(this.controller, {super.key});
  final ExpeditionController controller;

  @override
  State<ExpeditionIdentitySetup> createState() =>
      _ExpeditionIdentitySetupState();
}

class _ExpeditionIdentitySetupState extends State<ExpeditionIdentitySetup> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late ExplorerAvatarOption _avatar;
  bool _validated = false;

  static ExplorerAvatarOption _avatarFor(String? id) =>
      explorerAvatars.where((avatar) => avatar.id == id).firstOrNull ??
      explorerAvatars.first;

  @override
  void initState() {
    super.initState();
    final draft = widget.controller.draftIdentity;
    _name = TextEditingController(text: draft?.displayName ?? '');
    _avatar = _avatarFor(draft?.avatarId);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _chooseAvatar() async {
    final selected = await Navigator.of(context).push<ExplorerAvatarOption>(
      expeditionRoute(
        context,
        (_) => ExpeditionAvatarSelection(initial: _avatar),
      ),
    );
    if (mounted && selected != null) setState(() => _avatar = selected);
  }

  void _submit() {
    if (widget.controller.busy) return;
    setState(() => _validated = true);
    if (_form.currentState!.validate()) {
      FocusScope.of(context).unfocus();
      unawaited(widget.controller.setupIdentity(_name.text, _avatar.id));
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && MediaQuery.viewInsetsOf(context).bottom > 0) {
        FocusManager.instance.primaryFocus?.unfocus();
        return;
      }
      if (!didPop && !widget.controller.busy) {
        unawaited(widget.controller.leaveIdentitySetup());
      }
    },
    child: ExpeditionScene(
      back: widget.controller.busy
          ? null
          : () => unawaited(widget.controller.leaveIdentitySetup()),
      children: [
        ExplorerMascot(
          height: MediaQuery.viewInsetsOf(context).bottom > 0 ? 77 : 190,
        ),
        ExpeditionPanel(
          children: [
            const ExpeditionHeading(
              'Explorer ',
              'Identity',
              'Choose how you’ll appear across the outpost.',
            ),
            const SizedBox(height: 14),
            _AvatarPreview(avatar: _avatar, displayName: _name.text.trim()),
            const SizedBox(height: 9),
            ExpeditionButton(
              'Choose Avatar',
              icon: Icons.badge_outlined,
              primary: false,
              onPressed: widget.controller.busy
                  ? null
                  : () => unawaited(_chooseAvatar()),
            ),
            const SizedBox(height: 13),
            Form(
              key: _form,
              autovalidateMode: _validated
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: ExpeditionField(
                label: 'Display Name',
                controller: _name,
                icon: Icons.person_outline_rounded,
                maxLength: 24,
                enabled: !widget.controller.busy,
                action: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submit(),
                validator: (value) {
                  final name = value?.trim() ?? '';
                  if (name.runes.length < 2 ||
                      name.runes.length > 24 ||
                      RegExp(r'[\x00-\x1F\x7F]').hasMatch(name)) {
                    return 'Enter a display name with 2–24 characters.';
                  }
                  return null;
                },
              ),
            ),
            if (widget.controller.error case final String error) ...[
              const SizedBox(height: 10),
              ExpeditionNotice(error, error: true),
            ],
            const SizedBox(height: 16),
            ExpeditionButton(
              'Continue',
              busy: widget.controller.busy,
              onPressed: widget.controller.busy ? null : _submit,
            ),
          ],
        ),
      ],
    ),
  );
}

class ExpeditionAvatarSelection extends StatefulWidget {
  const ExpeditionAvatarSelection({required this.initial, super.key});
  final ExplorerAvatarOption initial;

  @override
  State<ExpeditionAvatarSelection> createState() =>
      _ExpeditionAvatarSelectionState();
}

class _ExpeditionAvatarSelectionState extends State<ExpeditionAvatarSelection> {
  late ExplorerAvatarOption selected = widget.initial;

  void _select(ExplorerAvatarOption avatar) {
    expeditionFeedback(context);
    setState(() => selected = avatar);
  }

  @override
  Widget build(BuildContext context) => ExpeditionScene(
    back: () => Navigator.pop(context),
    children: [
      const ExplorerMascot(height: 112),
      ExpeditionPanel(
        children: [
          const ExpeditionHeading(
            'Choose Your ',
            'Avatar',
            'Pick the portrait for your explorer identity.',
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: expeditionMotion(context)
                ? const Duration(milliseconds: 200)
                : Duration.zero,
            child: _AvatarPreview(key: ValueKey(selected.id), avatar: selected),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final avatar in explorerAvatars)
                Semantics(
                  button: true,
                  selected: avatar == selected,
                  label: avatar.name,
                  onTap: () => _select(avatar),
                  excludeSemantics: true,
                  child: Tooltip(
                    message: avatar.name,
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => _select(avatar),
                        child: Container(
                          width: 51,
                          height: 60,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: avatar == selected
                                  ? lime
                                  : const Color(0xff84abac),
                              width: 2,
                            ),
                            boxShadow: avatar == selected
                                ? const [
                                    BoxShadow(
                                      color: Color(0x7981bf31),
                                      blurRadius: 11,
                                    ),
                                  ]
                                : null,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.asset(avatar.asset, fit: BoxFit.cover),
                                if (avatar == selected)
                                  const Positioned(
                                    bottom: 2,
                                    right: 2,
                                    child: CircleAvatar(
                                      radius: 9,
                                      backgroundColor: lime,
                                      child: Icon(
                                        Icons.check_rounded,
                                        size: 14,
                                        color: ink,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 17),
          ExpeditionButton(
            'Use This Avatar',
            icon: Icons.check_rounded,
            onPressed: () => Navigator.pop(context, selected),
          ),
        ],
      ),
    ],
  );
}

class _AvatarPreview extends StatelessWidget {
  const _AvatarPreview({
    required this.avatar,
    this.displayName = '',
    super.key,
  });
  final ExplorerAvatarOption avatar;
  final String displayName;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: lime, width: 2),
          boxShadow: const [
            BoxShadow(color: Color(0x717eb332), blurRadius: 18),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Image.asset(
            avatar.asset,
            width: 126,
            height: 126,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        displayName.isEmpty ? avatar.name : displayName,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 17,
          fontWeight: FontWeight.w900,
        ),
      ),
      Text(
        avatar.role,
        textAlign: TextAlign.center,
        style: const TextStyle(color: mist),
      ),
    ],
  );
}
