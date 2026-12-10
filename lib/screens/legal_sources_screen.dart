import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models/legal_source_model.dart';
import 'compliance_state.dart' hide InspectionLot, ProjectRecord;
import 'compliance_ui.dart';

String _fmt(DateTime? d) {
  if (d == null) return '—';
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
}

class LegalSourcesScreen extends StatefulWidget {
  final ComplianceState state;
  final AppState appState;
  const LegalSourcesScreen({super.key, required this.state, required this.appState});

  @override
  State<LegalSourcesScreen> createState() => _LegalSourcesScreenState();
}

class _LegalSourcesScreenState extends State<LegalSourcesScreen> {
  AppState get app => widget.appState;

  String? _projectId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (app.apiProjects.isEmpty) await app.fetchProjects(query: {'isActive': true, 'limit': 100});
      if (mounted) setState(() {});
    });
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: error ? Colors.red : Colors.green),
    );
  }

  Future<void> _selectProject(String id) async {
    setState(() => _projectId = id);
    await Future.wait([app.loadLegalSources(id), app.loadGates(id)]);
  }
  Future<void> _refresh() async {
    if (_projectId == null) {
      // No project selected yet: reload the project list instead
      await app.fetchProjects(query: {'isActive': true, 'limit': 100});
      return;
    }
    await Future.wait([
      app.loadLegalSources(_projectId!),
      app.loadGates(_projectId!),
    ]);
  }
  Future<void> _add() async {
    if (_projectId == null) {
      _snack('Select a project first', error: true);
      return;
    }
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const _SourceDialog(),
    );
    if (body == null || !mounted) return;
    setState(() => _busy = true);
    final err = await app.createLegalSource(_projectId!, body);
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? 'Legal source added', error: err != null);
  }

  Future<void> _save(LegalSource s, String edition, String notes) async {
    setState(() => _busy = true);
    final err = await app.updateLegalSource(_projectId!, s.id, {
      'editionOrRevision': edition.trim().isEmpty ? null : edition.trim(),
      'notes': notes.trim().isEmpty ? null : notes.trim(),
    });
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? 'Source saved', error: err != null);
  }

  Future<void> _verify(LegalSource s) async {
    setState(() => _busy = true);
    final err = await app.verifyLegalSource(_projectId!, s.id);
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? '${s.name} verified', error: err != null);
  }

  bool get _allVerified => app.legalSources.isNotEmpty && app.legalSources.every((s) => s.verified);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.state, app]),
      builder: (context, _) {
        return RefreshIndicator(
          onRefresh: _refresh,
          child: CmPage(
            state: widget.state,
            title: 'Legal Sources & Standards',
            children: [
              _projectPicker(),
              const SizedBox(height: 14),
              CmSplit(
                main: CmCard(
                  title: 'Controlled Legal Source Set',
                  subtitle: 'Changing a verified source entry invalidates prior approvals for re-review.',
                  trailing: CmGhostButton('Add Source', onPressed: () {
                    if (!_busy) _add();
                  }),
                  child: _list(),
                ),
                side: _policy(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _projectPicker() {
    final projects = app.apiProjects;
    return DropdownButtonFormField<String>(
      value: projects.any((p) => p.id == _projectId) ? _projectId : null,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Project'),
      items: projects
          .map((p) => DropdownMenuItem(value: p.id, child: Text(p.projectName, overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: (v) {
        if (v != null) _selectProject(v);
      },
    );
  }

  Widget _list() {
    if (_projectId == null) {
      return const CmEmpty(title: 'Select a project', subtitle: 'Choose a project above to see its legal sources.');
    }
    if (app.isLoadingLegalSources) {
      return const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_busy) const Padding(padding: EdgeInsets.only(bottom: 10), child: LinearProgressIndicator()),
        if (app.legalSourcesError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(app.legalSourcesError!, style: const TextStyle(color: Colors.red, fontSize: 12)),
          ),
        if (app.legalSources.isEmpty)
          const CmEmpty(
            title: 'No legal sources yet',
            subtitle: 'Add the codes, rules and amendments that govern this project.',
          )
        else
          for (final s in app.legalSources) ...[
            _SourceRow(
              // Key includes status so fields reset after a reload.
              key: ValueKey('${s.id}-${s.verificationStatus}-${s.editionOrRevision}-${s.notes}'),
              source: s,
              busy: _busy,
              onSave: (edition, notes) => _save(s, edition, notes),
              onVerify: () => _verify(s),
            ),
            const SizedBox(height: 18),
          ],
      ],
    );
  }

  Widget _policy() {
    final verifiedCount = app.legalSources.where((s) => s.verified).length;
    final reReview = app.gates.where((g) => g.needsReview).length;
    return CmCard(
      title: 'Source Policy',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CmBanner(
            title: _allVerified ? 'VERIFIED' : 'BLOCKED',
            message: _allVerified
                ? 'All source entries are verified. Any later edit re-opens the affected approvals.'
                : 'All source entries must be verified before gate sign-off.',
            tone: _allVerified ? CmTone.ok : CmTone.danger,
          ),
          const SizedBox(height: 14),
          const Text(
            'CivilMind should store citations and independently drafted controls. It '
                'should not silently embed unverified clause text or outdated generic '
                'engineering values.',
            style: TextStyle(fontSize: 11, color: CmColors.muted, height: 1.5),
          ),
          const SizedBox(height: 14),
          CmKeyValue('Entries verified', '$verifiedCount/${app.legalSources.length}'),
          CmKeyValue('Gates awaiting re-review', '$reReview',
              valueTone: reReview > 0 ? CmTone.warn : null),
        ],
      ),
    );
  }
}

// ───────────────────────── Source row ─────────────────────────

class _SourceRow extends StatefulWidget {
  final LegalSource source;
  final bool busy;
  final void Function(String edition, String notes) onSave;
  final VoidCallback onVerify;
  const _SourceRow({
    super.key,
    required this.source,
    required this.busy,
    required this.onSave,
    required this.onVerify,
  });

  @override
  State<_SourceRow> createState() => _SourceRowState();
}

class _SourceRowState extends State<_SourceRow> {
  late final _edition = TextEditingController(text: widget.source.editionOrRevision);
  late final _notes = TextEditingController(text: widget.source.notes);

  @override
  void dispose() {
    _edition.dispose();
    _notes.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _edition.text.trim() != widget.source.editionOrRevision.trim() ||
          _notes.text.trim() != widget.source.notes.trim();

  @override
  Widget build(BuildContext context) {
    final s = widget.source;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(s.name,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: CmColors.text)),
            ),
            const SizedBox(width: 8),
            CmBadge(s.verified ? 'VERIFIED' : 'UNVERIFIED', tone: s.verified ? CmTone.ok : CmTone.danger),
          ],
        ),
        if (s.verified)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              'Verified${s.verifiedBy != null ? ' by ${s.verifiedBy}' : ''} · ${_fmt(s.verifiedAt)}',
              style: const TextStyle(fontSize: 10, color: CmColors.muted),
            ),
          ),
        const SizedBox(height: 10),
        TextField(
          controller: _edition,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(labelText: 'Edition / controlled version'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _notes,
          onChanged: (_) => setState(() {}),
          minLines: 1,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Amendment / gazette / authority reference'),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            CmGhostButton('Save', onPressed: () {
              if (_dirty && !widget.busy) widget.onSave(_edition.text, _notes.text);
            }),
            CmPrimaryButton(
              s.verified ? 'Verified' : 'Verify Source Entry',
              onPressed: s.verified || widget.busy
                  ? null
                  : () {
                if (_dirty) {
                  cmToast(context, 'Save your changes before verifying.', error: true);
                  return;
                }
                if (s.editionOrRevision.trim().isEmpty) {
                  cmToast(context, 'Record the controlled edition before verifying ${s.name}.',
                      error: true);
                  return;
                }
                widget.onVerify();
              },
            ),
          ],
        ),
      ],
    );
  }
}

// ───────────────────────── Add dialog ─────────────────────────

class _SourceDialog extends StatefulWidget {
  const _SourceDialog();

  @override
  State<_SourceDialog> createState() => _SourceDialogState();
}

class _SourceDialogState extends State<_SourceDialog> {
  final _name = TextEditingController();
  final _edition = TextEditingController();
  final _notes = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _edition.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _submit() {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'A source name is required.');
      return;
    }
    Navigator.pop(context, {
      'name': _name.text.trim(),
      if (_edition.text.trim().isNotEmpty) 'editionOrRevision': _edition.text.trim(),
      if (_notes.text.trim().isNotEmpty) 'notes': _notes.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add legal source', style: TextStyle(fontSize: 15)),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                ),
              TextField(
                controller: _name,
                decoration: const InputDecoration(
                  labelText: 'Source name',
                  hintText: 'e.g. TN Combined Development & Building Rules',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _edition,
                decoration: const InputDecoration(labelText: 'Edition / revision (optional)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notes,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Amendment / gazette reference (optional)'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: _submit, child: const Text('Add source')),
      ],
    );
  }
}