import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models/statutory_form_model.dart';
import 'compliance_state.dart' show ComplianceState;
import 'compliance_ui.dart';

const _applicabilityOptions = ['PENDING', 'REQUIRED', 'NA'];

String _appLabel(String v) => v == 'NA' ? 'N/A' : v[0] + v.substring(1).toLowerCase();

String _fmt(DateTime? d) {
  if (d == null) return '—';
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
}

/// Display info the backend doesn't store. Keyed by the record's `formId`.
/// If your backend uses different ids, adjust the keys; unknown ids fall back to the raw id.
const _catalog = <String, ({String title, String citation, String role})>{
  'FORM-01': (title: 'Form 1 — Structural Design Basis Report', citation: 'TNCDBR Rule 51(3) / Annexure XIV', role: 'Registered Structural Engineer'),
  'FORM-02': (title: 'Form 2 — Notice for Commencement of Work', citation: 'Annexure XIV', role: 'Registered Architect / Engineer'),
  'FORM-03': (title: 'Form 3 — Progress Certificate: Plinth Stage', citation: 'TNCDBR Rule 20 / Annexure XIV', role: 'Applicable registered professionals'),
  'FORM-04': (title: 'Form 4 — Progress Certificate: Last Storey', citation: 'TNCDBR Rule 20 / Annexure XIV', role: 'Applicable registered professionals'),
  'FORM-05': (title: 'Form 5 — Completion Report', citation: 'TNCDBR Rule 20 / Annexure XIV', role: 'Applicant / registered professionals'),
  'FORM-06': (title: 'Form 6 — Building Completion Certificate by RA / RE', citation: 'Annexure XIV', role: 'Registered Architect / Engineer'),
  'FORM-07': (title: 'Form 7 — Completion Certificate by Registered Construction Engineer', citation: 'Annexure XIV', role: 'Registered Construction Engineer'),
  'FORM-08': (title: 'Form 8 — Completion Certificate by Registered Structural Engineer', citation: 'Annexure XIV', role: 'Registered Structural Engineer'),
  'FORM-09': (title: 'Form 9 — Supervision Certificate', citation: 'Annexure XIV', role: 'Registered professional supervising the work'),
  'FORM-10': (title: 'Form 10 — Structural Stability Certificate', citation: 'Annexure XIV', role: 'Registered Structural Engineer'),
  'FORM-11': (title: 'Fire & Life Safety Compliance Certificate / NOC', citation: 'Project-specific', role: 'Fire & Life Safety Consultant'),
  'FORM-12': (title: 'Lift / Electrical / Utility Statutory Clearances', citation: 'Project-specific', role: 'MEP Lead'),
};

({String title, String citation, String role}) _info(String formId) =>
    _catalog[formId] ?? (title: formId, citation: '', role: '');

class StatutoryFormsScreen extends StatefulWidget {
  final ComplianceState state;
  final AppState appState;
  const StatutoryFormsScreen({super.key, required this.state, required this.appState});

  @override
  State<StatutoryFormsScreen> createState() => _StatutoryFormsScreenState();
}

class _StatutoryFormsScreenState extends State<StatutoryFormsScreen> {
  AppState get app => widget.appState;

  String? _projectId;
  String? _gateFilter; // gate business code; null = all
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
    setState(() {
      _projectId = id;
      _gateFilter = null;
    });
    await Future.wait([app.loadForms(id), app.loadGates(id), app.loadEvidenceFor(id)]);
  }

  Future<void> _reload() async {
    if (_projectId != null) await app.loadForms(_projectId!, gateId: _gateFilter);
  }
  Future<void> _refresh() async {
    if (_projectId == null) {
      // No project selected yet: reload the project list instead
      await app.fetchProjects(query: {'isActive': true, 'limit': 100});
      return;
    }
    await Future.wait([
      app.loadForms(_projectId!, gateId: _gateFilter),
      app.loadGates(_projectId!),
      app.loadEvidenceFor(_projectId!),
    ]);
  }
  Future<void> _init() async {
    setState(() => _busy = true);
    final err = await app.initForms(_projectId!);
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? 'Statutory forms initialized', error: err != null);
  }

  Future<void> _changeApplicability(StatutoryFormRecord f, String v) async {
    if (v == f.applicability) return;
    if (v == 'NA') {
      final reason = await _askNaReason(f);
      if (reason == null || !mounted) return;
      f.applicability = 'NA';
      f.naReason = reason;
      setState(() => _busy = true);
      // N/A is not a bypass: record the reason, then sign it with the logged-in identity.
      final err = await app.signForm(_projectId!, f, gateFilter: _gateFilter);
      if (!mounted) return;
      setState(() => _busy = false);
      _snack(err ?? '${f.formId} recorded as N/A', error: err != null);
      if (err != null) _reload();
      return;
    }
    f.applicability = v;
    setState(() => _busy = true);
    final err = await app.updateFormAndReload(_projectId!, f, gateFilter: _gateFilter);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) _snack(err, error: true);
  }

  Future<String?> _askNaReason(StatutoryFormRecord f) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Mark ${f.formId} not applicable', style: const TextStyle(fontSize: 15)),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: c,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Recorded reason',
              helperText: 'Signed with your logged-in identity.',
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (c.text.trim().isEmpty) {
                cmToast(ctx, 'N/A requires a recorded reason.', error: true);
                return;
              }
              Navigator.pop(ctx, true);
            },
            child: const Text('Record N/A'),
          ),
        ],
      ),
    );
    final text = c.text.trim();
    c.dispose();
    return ok == true ? text : null;
  }

  Future<void> _attach(StatutoryFormRecord f) async {
    final result = await FilePicker.platform.pickFiles(withData: false);
    final file = result?.files.single;
    if (file == null || file.path == null) return;
    setState(() => _busy = true);
    final err = await app.uploadFormProofs(
        projectId: _projectId!,
        form: f,
        filePath: file.path!,
        fileName: file.name,
        gateFilter: _gateFilter);
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? 'Proof uploaded', error: err != null);
  }

  Future<void> _sign(StatutoryFormRecord f) async {
    if (f.applicability != 'REQUIRED') {
      _snack('Set applicability to Required before signing.', error: true);
      return;
    }
    if (f.evidenceIds.isEmpty) {
      _snack('Attach the signed record as evidence first.', error: true);
      return;
    }
    setState(() => _busy = true);
    final err = await app.signForm(_projectId!, f, gateFilter: _gateFilter);
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? '${f.formId} signed and accepted', error: err != null);
  }

  void _open(StatutoryFormRecord f) {
    final info = _info(f.formId);
    final files = app.evidence.where((e) => f.evidenceIds.contains(e.id)).toList();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(info.title, style: const TextStyle(fontSize: 15)),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (info.citation.isNotEmpty)
                  Text(info.citation, style: const TextStyle(fontSize: 11.5, color: CmColors.muted)),
                const SizedBox(height: 10),
                Text('Gate ${f.gateId}${info.role.isEmpty ? '' : ' · ${info.role}'}',
                    style: const TextStyle(fontSize: 11.5, color: CmColors.text)),
                if (f.naReason.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  CmBanner(message: 'N/A reason: ${f.naReason}', tone: CmTone.neutral),
                ],
                const SizedBox(height: 12),
                const Text('Evidence',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: CmColors.text)),
                const SizedBox(height: 4),
                if (files.isEmpty)
                  const Text('No evidence attached.', style: TextStyle(fontSize: 11, color: CmColors.muted))
                else
                  ...files.map((e) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('${e.originalName ?? '(unnamed file)'} · sha256:${e.sha256.length > 12 ? e.sha256.substring(0, 12) : e.sha256}…',
                        style: const TextStyle(fontSize: 10.5, color: CmColors.muted)),
                  )),
                if (f.signedByName != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Signed by ${f.signedByName}'
                        '${f.signedByRole != null ? ' · ${f.signedByRole}' : ''}'
                        '${f.signedByReg != null ? ' · Reg. ${f.signedByReg}' : ''} · ${_fmt(f.signedAt)}',
                    style: const TextStyle(fontSize: 10.5, color: CmColors.text),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          if (f.isDraft && f.applicability == 'REQUIRED') ...[
            OutlinedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _attach(f);
              },
              child: const Text('Attach evidence'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _sign(f);
              },
              child: const Text('Sign & accept'),
            ),
          ],
        ],
      ),
    );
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
            title: 'Statutory Forms',
            children: [
              _projectPicker(),
              const SizedBox(height: 14),
              CmCard(
                title: 'Statutory Forms & Authority Records',
                subtitle: 'Applicability must be project-specific. "N/A" requires a recorded reason '
                    'and professional sign-off — it is not a bypass button.',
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
      return const CmEmpty(title: 'Select a project', subtitle: 'Choose a project above to see its statutory forms.');
    }
    if (app.isLoadingForms) {
      return const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
    }
    if (app.formsError != null) {
      return Text(app.formsError!, style: const TextStyle(color: Colors.red, fontSize: 12));
    }
    if (app.statutoryForms.isEmpty && _gateFilter == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Statutory forms have not been initialized for this project.',
              style: TextStyle(fontSize: 12, color: CmColors.muted)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _busy ? null : _init,
            child: _busy
                ? const SizedBox(
                width: 18, height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Initialize statutory forms'),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String?>(
          value: _gateFilter,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Filter by gate'),
          items: [
            const DropdownMenuItem<String?>(value: null, child: Text('All gates')),
            ...app.gates.map((g) => DropdownMenuItem<String?>(
              value: g.gateId,
              child: Text('${g.gateId} · ${g.title}', overflow: TextOverflow.ellipsis),
            )),
          ],
          onChanged: (v) {
            setState(() => _gateFilter = v);
            _reload();
          },
        ),
        const SizedBox(height: 12),
        if (_busy) const Padding(padding: EdgeInsets.only(bottom: 10), child: LinearProgressIndicator()),
        if (app.statutoryForms.isEmpty)
          const CmEmpty(title: 'No forms for this gate', subtitle: 'Pick another gate or clear the filter.')
        else
          ...app.statutoryForms.map(_card),
      ],
    );
  }

  Widget _card(StatutoryFormRecord f) {
    final info = _info(f.formId);
    final tone = switch (f.status) {
      'COMPLETE' => CmTone.ok,
      'NA' => CmTone.neutral,
      _ => CmTone.warn,
    };
    final statusLabel = switch (f.status) {
      'COMPLETE' => 'ACCEPTED',
      'NA' => 'N/A',
      _ => 'PENDING',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: CmColors.border),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CmBadge(f.formId, tone: CmTone.info),
              const SizedBox(width: 8),
              CmBadge(f.gateId, tone: CmTone.neutral),
              const Spacer(),
              CmBadge(statusLabel, tone: tone),
            ],
          ),
          const SizedBox(height: 8),
          Text(info.title,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: CmColors.text, height: 1.35)),
          if (info.citation.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(info.citation, style: const TextStyle(fontSize: 10, color: CmColors.muted)),
          ],
          if (info.role.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(info.role, style: const TextStyle(fontSize: 10.5, color: CmColors.muted, height: 1.35)),
          ],
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: IgnorePointer(
                  ignoring: !f.isDraft || _busy,
                  child: Opacity(
                    opacity: f.isDraft ? 1 : 0.6,
                    child: CmSelect<String>(
                      label: 'Applicability',
                      value: f.applicability,
                      options: _applicabilityOptions,
                      labelOf: _appLabel,
                      onChanged: (v) => _changeApplicability(f, v),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              CmGhostButton('Open', onPressed: () => _open(f)),
            ],
          ),
        ],
      ),
    );
  }
}