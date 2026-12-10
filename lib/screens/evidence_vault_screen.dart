import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../models/evidence_record.dart';
import 'compliance_state.dart';
import 'compliance_ui.dart';

const _contextKinds = ['general', 'gate', 'lot', 'control', 'form'];

String _fmtDateTime(DateTime? d) {
  if (d == null) return '—';
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
}

class EvidenceVaultScreen extends StatefulWidget {
  final ComplianceState state;
  final AppState appState;
  const EvidenceVaultScreen({super.key, required this.state, required this.appState});

  @override
  State<EvidenceVaultScreen> createState() => _EvidenceVaultScreenState();
}

class _EvidenceVaultScreenState extends State<EvidenceVaultScreen> {
  AppState get app => widget.appState;

  String? _projectId;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (app.apiProjects.isEmpty) {
        await app.fetchProjects(query: {'isActive': true, 'limit': 100});
      }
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
    await app.loadEvidenceFor(id);
  }
  Future<void> _refresh() async {
    if (_projectId == null) {
      // No project selected yet: reload the project list instead
      await app.fetchProjects(query: {'isActive': true, 'limit': 100});
      return;
    }
    await app.loadEvidenceFor(_projectId!);
  }
  Future<void> _upload() async {
    if (_projectId == null) {
      _snack('Select a project first', error: true);
      return;
    }
    final picked = await showDialog<_UploadChoice>(
      context: context,
      builder: (_) => const _UploadDialog(),
    );
    if (picked == null || !mounted) return;

    setState(() => _uploading = true);
    final err = await app.uploadEvidence(
      projectId: _projectId!,
      filePath: picked.path,
      fileName: picked.name,
      contextKind: picked.kind,
      contextRefId: picked.refId,
    );
    if (!mounted) return;
    setState(() => _uploading = false);
    _snack(err ?? 'Evidence uploaded', error: err != null);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.state, app]),
      builder: (context, _) {
        return RefreshIndicator(
          onRefresh: _refresh,
          child: CmPage(
            state: widget.state,
            title: 'Evidence Vault',
            children: [
              _projectPicker(),
              const SizedBox(height: 14),
              CmCard(
                title: 'Evidence Vault',
                subtitle: 'Each file is stored with a server-side SHA-256 hash, the uploader\'s '
                    'role and the record it supports. Evidence cannot be satisfied by a Boolean checkbox.',
                trailing: CmGhostButton(
                  _uploading ? 'Uploading…' : 'Upload Evidence',
                  onPressed: _uploading ? null : _upload,
                ),
                child: _body(),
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

  Widget _body() {
    if (_projectId == null) {
      return const CmEmpty(
        title: 'Select a project',
        subtitle: 'Choose a project above to see its evidence objects.',
      );
    }
    if (app.isLoadingEvidence) {
      return const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_uploading) const Padding(padding: EdgeInsets.only(bottom: 10), child: LinearProgressIndicator()),
        if (app.evidenceError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(app.evidenceError!, style: const TextStyle(color: Colors.red, fontSize: 12)),
          ),
        if (app.evidence.isEmpty)
          const CmEmpty(
            title: 'No evidence objects',
            subtitle: 'Upload a photo, test report or certificate to start the record.',
          )
        else
          ...app.evidence.map(_card),
      ],
    );
  }

  Widget _card(EvidenceRecord e) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: CmColors.border),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CmBadge(e.id.length > 6 ? 'EV-${e.id.substring(e.id.length - 6).toUpperCase()}' : e.id,
                  tone: CmTone.info),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  e.originalName ?? '(unnamed file)',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: CmColors.text),
                ),
              ),
              CmBadge(
                e.contextRefId == null ? e.contextKind.toUpperCase() : '${e.contextKind.toUpperCase()} · ${e.contextRefId}',
                tone: CmTone.neutral,
              ),
            ],
          ),
          if (e.isImage) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.network(
                e.proofUrl!,
                height: 120,
                fit: BoxFit.cover,
                errorBuilder: (_, error, __) {
                  debugPrint('Evidence image failed "${e.proofUrl}": $error');
                  return const SizedBox(
                    height: 40,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Preview unavailable', style: TextStyle(fontSize: 10.5, color: CmColors.muted)),
                    ),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 6),
          SelectableText(
            'sha256:${e.sha256}',
            style: const TextStyle(fontSize: 9.5, fontFamily: 'monospace', color: CmColors.muted),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${e.proofType ?? 'file'} · uploaded ${_fmtDateTime(e.createdAt)}'
                      '${e.uploadedByRole.isNotEmpty ? ' by ${e.uploadedByRole}' : ''}',
                  style: const TextStyle(fontSize: 10, color: CmColors.muted),
                ),
              ),
              if ((e.proofUrl ?? '').isNotEmpty)
                TextButton.icon(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 28)),
                  icon: const Icon(Icons.link, size: 14),
                  label: const Text('Copy link', style: TextStyle(fontSize: 11)),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: e.proofUrl!));
                    _snack('Link copied');
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── Upload dialog ─────────────────────────

class _UploadChoice {
  final String path;
  final String name;
  final String kind;
  final String? refId;
  _UploadChoice(this.path, this.name, this.kind, this.refId);
}

class _UploadDialog extends StatefulWidget {
  const _UploadDialog();

  @override
  State<_UploadDialog> createState() => _UploadDialogState();
}

class _UploadDialogState extends State<_UploadDialog> {
  final _refId = TextEditingController();
  String _kind = 'general';
  String? _path;
  String? _name;
  String? _error;

  @override
  void dispose() {
    _refId.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(withData: false);
    final f = result?.files.single;
    if (f == null) return;
    if (f.path == null) {
      setState(() => _error = 'Could not read that file from the device.');
      return;
    }
    setState(() {
      _path = f.path;
      _name = f.name;
      _error = null;
    });
  }

  void _submit() {
    if (_path == null) {
      setState(() => _error = 'Choose a file first.');
      return;
    }
    final ref = _refId.text.trim();
    Navigator.pop(
      context,
      _UploadChoice(_path!, _name!, _kind, (_kind == 'general' || ref.isEmpty) ? null : ref),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Upload evidence', style: TextStyle(fontSize: 15)),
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
              OutlinedButton.icon(
                onPressed: _pickFile,
                icon: const Icon(Icons.attach_file, size: 18),
                label: Text(_name ?? 'Choose file', overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _kind,
                decoration: const InputDecoration(labelText: 'Linked to'),
                items: _contextKinds
                    .map((k) => DropdownMenuItem(value: k, child: Text(k[0].toUpperCase() + k.substring(1))))
                    .toList(),
                onChanged: (v) => setState(() => _kind = v ?? _kind),
              ),
              if (_kind != 'general') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _refId,
                  decoration: InputDecoration(
                    labelText: '$_kind ID (optional)',
                    hintText: 'ID of the $_kind this evidence supports',
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: _submit, child: const Text('Upload')),
      ],
    );
  }
}