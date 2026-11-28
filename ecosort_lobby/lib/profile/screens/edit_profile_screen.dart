import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../../ui/outpost_style.dart';
import '../../ui/game_controls.dart';
import '../models/profile_models.dart';
import '../widgets/profile_widgets.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({
    required this.initialName,
    required this.initialAvatarId,
    required this.onSave,
    this.avatars = explorerAvatars,
    super.key,
  });

  final String initialName;
  final String initialAvatarId;
  final Future<void> Function(String displayName, String avatarId) onSave;
  final List<ExplorerAvatarOption> avatars;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameController = TextEditingController(
    text: widget.initialName,
  );
  late String _selectedAvatarId = widget.initialAvatarId;
  String? _validationError;
  bool _saving = false;

  static final RegExp _controlChars = RegExp(r'[\x00-\x1F\x7F]');

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String? _validate(String raw) {
    if (_controlChars.hasMatch(raw)) {
      return 'Display name cannot contain control characters.';
    }
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return 'Display name cannot be empty.';
    }
    if (trimmed.runes.length < 2) {
      return 'Display name must be at least 2 characters.';
    }
    if (trimmed.runes.length > 24) {
      return 'Display name must be 24 characters or fewer.';
    }
    return null;
  }

  Future<void> _submit() async {
    final err = _validate(_nameController.text);
    if (err != null) {
      setState(() => _validationError = err);
      return;
    }
    setState(() {
      _validationError = null;
      _saving = true;
    });
    try {
      await widget.onSave(_nameController.text.trim(), _selectedAvatarId);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _validationError =
              'Could not save profile changes. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.avatars.firstWhere(
      (a) => a.id == _selectedAvatarId,
      orElse: () => widget.avatars.first,
    );

    return Scaffold(
      backgroundColor: OutpostColors.ink,
      appBar: outpostAppBar(context, title: 'Customize Explorer'),
      body: OutpostBackdrop(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
            children: [
              // Live Preview
              OutpostFrame(
                padding: const EdgeInsets.fromLTRB(17, 32, 17, 16),
                child: Row(
                  children: [
                    ExplorerPortrait(
                      asset: selected.asset,
                      size: 68,
                      borderColor: GameColors.gold,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selected.role.toUpperCase(),
                            style: outpostLabel(10.5, color: GameColors.gold),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _nameController.text.trim().isEmpty
                                ? 'Explorer'
                                : _nameController.text.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GameType.text(19, weight: 820),
                          ),
                          Text(
                            'Portrait: ${selected.name}',
                            style: GameType.text(12.5, color: GameColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Display Name Input
              Text(
                'DISPLAY NAME',
                style: outpostLabel(11, color: GameColors.mint),
              ),
              const SizedBox(height: 6),
              TextField(
                key: const ValueKey('edit-profile-name'),
                controller: _nameController,
                maxLength: 24,
                onChanged: (_) => setState(() => _validationError = null),
                style: GameType.text(15),
                decoration: InputDecoration(
                  hintText: 'Enter explorer name (2–24 chars)',
                  hintStyle: GameType.text(14, color: GameColors.muted),
                  errorText: _validationError,
                  filled: true,
                  fillColor: OutpostColors.well,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: OutpostColors.metal),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: OutpostColors.metal),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(
                      color: OutpostColors.lime,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Avatar Gallery
              Text(
                'EXPLORER PORTRAITS (${widget.avatars.length})',
                style: outpostLabel(11, color: GameColors.gold),
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: widget.avatars.length,
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 112,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.82,
                ),
                itemBuilder: (_, index) {
                  final avatar = widget.avatars[index];
                  final isSelected = avatar.id == _selectedAvatarId;
                  return Semantics(
                    button: true,
                    selected: isSelected,
                    label: '${avatar.name}, ${avatar.role}',
                    child: InkWell(
                      key: ValueKey('avatar-option-${avatar.id}'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () =>
                          setState(() => _selectedAvatarId = avatar.id),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? GameColors.gold.withValues(alpha: 0.16)
                              : GameColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? GameColors.gold
                                : GameColors.edge,
                            width: isSelected ? 1.8 : 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.asset(
                                  avatar.asset,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  excludeFromSemantics: true,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.person_outline_rounded,
                                    color: GameColors.muted,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              avatar.name.split(' ').first,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GameType.text(
                                11.5,
                                weight: isSelected ? 780 : 600,
                                color: isSelected
                                    ? GameColors.gold
                                    : GameColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const ValueKey('edit-profile-cancel'),
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        side: const BorderSide(color: OutpostColors.metal),
                        foregroundColor: GameColors.ink,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GameAction(
                      _saving ? 'Saving…' : 'Save Profile',
                      key: const ValueKey('edit-profile-save'),
                      onPressed: _saving ? null : _submit,
                      branded: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
