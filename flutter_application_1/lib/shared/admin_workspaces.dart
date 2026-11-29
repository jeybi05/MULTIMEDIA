part of '../main.dart';

extension _AdminWorkspaces on _AdminDashboardState {
  Widget _adminContent(bool compact) {
    final overview =
        _selectedModule == _AdminModule.dashboard &&
        (_selectedSection == null || _selectedSection == 'System Overview');
    final content = overview ? _overview() : _sectionPage(compact);
    if (!compact) return content;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _selectedModule.label,
          style: const TextStyle(
            color: _adminRail,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final section in _selectedModule.sections)
              ChoiceChip(
                key: ValueKey('admin-quick-section-$section'),
                label: Text(section),
                selected:
                    _selectedSection == section ||
                    (overview && section == 'System Overview'),
                onSelected: (_) => _openAdminSection(_selectedModule, section),
              ),
          ],
        ),
        const SizedBox(height: 18),
        content,
      ],
    );
  }

  Widget _plannedAdminWorkspace() {
    return _workspaceCard(
      icon: _selectedModule.icon,
      title: _selectedSection ?? _selectedModule.label,
      description: 'Management tools for this workspace are pending.',
      child: _selectedSection == null
          ? Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final section in _selectedModule.sections)
                  OutlinedButton(
                    onPressed: () =>
                        _openAdminSection(_selectedModule, section),
                    child: Text(section),
                  ),
              ],
            )
          : null,
    );
  }

  Widget _websitePreviewWorkspace() {
    final about = _selectedSection == 'About';
    return _workspaceCard(
      icon: Icons.language_rounded,
      title: about ? 'About EcoSort' : 'Public Home',
      description: 'Open the public page included in this demo workspace.',
      child: FilledButton.icon(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => about
                ? const EcoSortAboutPage()
                : PublicHomePage(autoAnimate: false, supabase: widget.supabase),
          ),
        ),
        icon: const Icon(Icons.open_in_new_rounded, size: 16),
        label: const Text('Open Preview'),
      ),
    );
  }

  Widget _adminAuditWorkspace() {
    return _workspaceCard(
      icon: Icons.history_rounded,
      title: 'Audit Logs',
      description: 'Illustrative administrative events for the demo.',
      child: Column(
        children: [
          for (final entry in _AdminProfileSecurityScreenState._auditEntries)
            _AuditTrailRow(
              date: entry.date,
              action: entry.action,
              actor: entry.actor,
              result: entry.result,
            ),
        ],
      ),
    );
  }

  Widget _signOutWorkspace() {
    return _workspaceCard(
      icon: Icons.logout_rounded,
      title: 'Logout',
      description:
          'End the current admin session and return to the login screen.',
      child: FilledButton(onPressed: _signOut, child: const Text('Log out')),
    );
  }

  Widget _mediaWorkspace() {
    const assets = [
      (
        'Tropical lagoon',
        'assets/expedition/lagoon.jpg',
        ['Images', 'Artwork', 'Game Assets'],
      ),
      (
        'Official EcoSort logo',
        'assets/expedition/logo.png',
        ['Images', 'Artwork', 'Game Assets'],
      ),
      (
        'Captain Shelly',
        'assets/expedition/shelly.png',
        ['Images', 'Artwork', 'Game Assets'],
      ),
    ];
    final section = _selectedSection;
    if (section == 'Icons') {
      return _workspaceCard(
        icon: Icons.interests_outlined,
        title: section!,
        description: 'Icons used in the waste guide and admin console.',
        child: const Wrap(
          spacing: 14,
          runSpacing: 12,
          children: [
            _ExpeditionIcon(icon: Icons.eco_outlined),
            _ExpeditionIcon(icon: Icons.recycling_rounded),
            _ExpeditionIcon(icon: Icons.warning_amber_rounded),
            _ExpeditionIcon(icon: Icons.delete_sweep_rounded),
            _ExpeditionIcon(icon: Icons.emoji_events_outlined),
          ],
        ),
      );
    }
    return _workspaceCard(
      icon: Icons.perm_media_outlined,
      title: section ?? 'Media Library',
      description: 'Browse artwork bundled with EcoSort.',
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final (name, path, sections) in assets)
            if (section == null || sections.contains(section))
              Container(
                width: 208,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: _surface,
                  border: Border.all(color: _border),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ColoredBox(
                      color: _adminRail,
                      child: Image.asset(
                        path,
                        height: 124,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Text(
                        name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _workspaceCard({
    required IconData icon,
    required String title,
    required String description,
    Widget? child,
  }) {
    return SizedBox(
      width: double.infinity,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: _surface,
          border: Border.all(color: _border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ExpeditionIcon(icon: icon),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                color: _adminRail,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: const TextStyle(color: _muted, height: 1.45),
            ),
            if (child != null) ...[const SizedBox(height: 18), child],
          ],
        ),
      ),
    );
  }
}
