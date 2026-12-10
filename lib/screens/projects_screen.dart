import 'package:flutter/material.dart';
import '../app_state.dart';
import '../boq/boq_state.dart';
import '../theme/app_theme.dart';
import '../widgets/project_record.dart';
import 'new_project_screen.dart';

const _statuses = ['Planning', 'Active', 'On Hold', 'Completed'];
const _types = ['Residential', 'Commercial', 'Villa', 'Renovation', 'Apartment'];

class ProjectsScreen extends StatefulWidget {
  final AppState appState;
  final BoqState boqState;
  const ProjectsScreen({super.key, required this.appState, required this.boqState});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  final _searchCtrl = TextEditingController();
  String? _statusFilter; // null = all

  AppState get app => widget.appState;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() {
    final search = _searchCtrl.text.trim();
    return app.fetchProjects(query: {
      if (search.isNotEmpty) 'search': search,
      if (_statusFilter != null) 'status': _statusFilter,
      'isActive': true,
      'limit': 100,
    });
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: error ? Colors.red : Colors.green),
    );
  }

  Future<void> _openNew() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NewProjectScreen(boqState: widget.boqState, appState: app)),
    );
    if (mounted) _load();
  }

  Future<void> _edit(ProjectRecord p) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _EditProjectDialog(project: p, appState: app),
    );
    if (saved == true && mounted) {
      _snack('Project updated');
      _load(); // refetch so the row shows the saved values
    }
  }

  Future<void> _delete(ProjectRecord p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete project?'),
        content: Text('"${p.projectName}" will be removed from your projects list.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final err = await app.deleteProject(p.id);
    if (!mounted) return;
    _snack(err ?? 'Project deleted', error: err != null);
    if (err == null) _load();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Projects',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.text)),
                ElevatedButton.icon(
                  onPressed: _openNew,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('New Project'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  constraints: const BoxConstraints(maxWidth: 350, minWidth: 220),
                  child: TextField(
                    controller: _searchCtrl,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _load(),
                    decoration: InputDecoration(
                      hintText: 'Search projects...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _searchCtrl.text.isEmpty
                          ? null
                          : IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          _load();
                        },
                      ),
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String?>(
                      value: _statusFilter,
                      hint: const Text('All Status'),
                      items: [
                        const DropdownMenuItem<String?>(value: null, child: Text('All Status')),
                        ..._statuses.map((s) => DropdownMenuItem<String?>(value: s, child: Text(s))),
                      ],
                      onChanged: (v) {
                        setState(() => _statusFilter = v);
                        _load();
                      },
                    ),
                  ),
                ),
                IconButton(onPressed: _load, icon: const Icon(Icons.refresh), tooltip: 'Refresh'),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(child: _buildTable()),
          ],
        ),
      ),
    );
  }

  Widget _buildTable() {
    if (app.isLoadingProjects && app.apiProjects.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (app.projectsError != null && app.apiProjects.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(app.projectsError!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );
    }
    if (app.apiProjects.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 150),
            Center(child: Text('No projects found.', style: TextStyle(color: AppColors.textMuted))),
          ],
        ),
      );
    }

    // Wrap the entire container/horizontally-scrollable view with RefreshIndicator
    return RefreshIndicator(
      onRefresh: _load,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: 960,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  _header(),
                  for (final p in app.apiProjects) _row(p),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
  // ... (Keep your existing _header, _row, _fmtDate, and _EditProjectDialog classes below as they are)
  static const _hStyle = TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textMuted);

  Widget _header() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: const Row(
        children: [
          SizedBox(width: 120, child: Text('ID', style: _hStyle)),
          SizedBox(width: 170, child: Text('Project Name', style: _hStyle)),
          SizedBox(width: 120, child: Text('Type', style: _hStyle)),
          SizedBox(width: 90, child: Text('Sq.Ft', style: _hStyle)),
          SizedBox(width: 70, child: Text('Floors', style: _hStyle)),
          SizedBox(width: 110, child: Text('Status', style: _hStyle)),
          SizedBox(width: 120, child: Text('Start Date', style: _hStyle)),
          SizedBox(width: 100, child: Text('Actions', style: _hStyle)),
        ],
      ),
    );
  }

  Widget _row(ProjectRecord p) {
    final status = p.status.toString();
    final statusColor = switch (status) {
      'Active' => Colors.green,
      'Planning' => Colors.blue,
      'Completed' => Colors.teal,
      _ => Colors.orange,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF1F5F9)))),
      child: Row(
        children: [
          SizedBox(width: 120, child: Text(p.projectCode?.toString() ?? '—', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
          SizedBox(width: 170, child: Text(p.projectName, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.navy))),
          SizedBox(width: 120, child: Text(p.projectType.toString(), style: const TextStyle(fontSize: 13, color: AppColors.textMuted))),
          SizedBox(width: 90, child: Text(p.builtUpArea.toString(), style: const TextStyle(fontSize: 13))),
          SizedBox(width: 70, child: Text(p.numberOfFloors.toString(), style: const TextStyle(fontSize: 13))),
          SizedBox(
            width: 110,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                child: Text(status, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: statusColor)),
              ),
            ),
          ),
          SizedBox(width: 120, child: Text(_fmtDate(p.startDate), style: const TextStyle(fontSize: 13, color: AppColors.textMuted))),
          SizedBox(
            width: 100,
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  tooltip: 'Edit',
                  onPressed: () => _edit(p),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                  tooltip: 'Delete',
                  onPressed: () => _delete(p),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _fmtDate(dynamic v) {
  final d = v is DateTime ? v : DateTime.tryParse(v?.toString() ?? '');
  if (d == null) return '—';
  final l = d.toLocal();
  return '${l.year}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')}';
}

// ───────────────────────── Edit dialog ─────────────────────────

class _EditProjectDialog extends StatefulWidget {
  final ProjectRecord project;
  final AppState appState;
  const _EditProjectDialog({required this.project, required this.appState});

  @override
  State<_EditProjectDialog> createState() => _EditProjectDialogState();
}

class _EditProjectDialogState extends State<_EditProjectDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.project.projectName);
  late final _client = TextEditingController(text: widget.project.clientName?.toString() ?? '');
  late final _address = TextEditingController(text: widget.project.siteAddress?.toString() ?? '');
  late final _area = TextEditingController(text: widget.project.builtUpArea.toString());
  late final _floors = TextEditingController(text: widget.project.numberOfFloors.toString());
  late String? _type = _types.contains(widget.project.projectType.toString()) ? widget.project.projectType.toString() : null;
  late String? _status = _statuses.contains(widget.project.status.toString()) ? widget.project.status.toString() : null;
  late bool _isActive = widget.project.isActive ?? true;
  late DateTime? _startDate = widget.project.startDate is DateTime
      ? widget.project.startDate as DateTime
      : DateTime.tryParse(widget.project.startDate?.toString() ?? '');
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _client, _address, _area, _floors]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final err = await widget.appState.updateProject(widget.project.id, {
      'projectName': _name.text.trim(),
      'clientName': _client.text.trim(),
      'siteAddress': _address.text.trim(),
      'builtUpArea': double.tryParse(_area.text) ?? 0,
      'numberOfFloors': int.tryParse(_floors.text) ?? 1,
      if (_type != null) 'projectType': _type,
      if (_status != null) 'status': _status,
      if (_startDate != null) 'startDate': _startDate!.toIso8601String(),
      'isActive': _isActive,
    });

    if (!mounted) return;
    if (err != null) {
      setState(() {
        _saving = false;
        _error = err;
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit project'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                  ),
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Project name'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                TextFormField(
                  controller: _client,
                  decoration: const InputDecoration(labelText: 'Client name'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                TextFormField(
                  controller: _address,
                  decoration: const InputDecoration(labelText: 'Site address'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _area,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Built-up area (sqft)'),
                        validator: (v) => double.tryParse(v ?? '') == null ? 'Number' : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _floors,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Floors'),
                        validator: (v) => int.tryParse(v ?? '') == null ? 'Number' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _type,
                  decoration: const InputDecoration(labelText: 'Project type'),
                  items: _types.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                  onChanged: (v) => setState(() => _type = v),
                ),
                DropdownButtonFormField<String>(
                  value: _status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: _statuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setState(() => _status = v),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _saving ? null : _pickDate,
                  child: Text('Start date: ${_fmtDate(_startDate)}'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  value: _isActive,
                  onChanged: (v) => setState(() => _isActive = v),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Save'),
        ),
      ],
    );
  }
}