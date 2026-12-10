import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';

class ProjectDetailPage extends StatefulWidget {
  final AppState appState;
  final String projectId;
  const ProjectDetailPage({super.key, required this.appState, required this.projectId});

  @override
  State<ProjectDetailPage> createState() => _ProjectDetailPageState();
}

class _ProjectDetailPageState extends State<ProjectDetailPage> {
  final _nameCtrl = TextEditingController();
  final _clientCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _floorsCtrl = TextEditingController();

  bool _saving = false;
  bool _deleting = false;
  String? _actionError;
  bool _prefilled = false;

  AppState get appState => widget.appState;

  @override
  void initState() {
    super.initState();
    appState.fetchProject(widget.projectId);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _clientCtrl.dispose();
    _addressCtrl.dispose();
    _areaCtrl.dispose();
    _floorsCtrl.dispose();
    super.dispose();
  }

  void _prefillIfNeeded() {
    if (_prefilled) return;
    final p = appState.currentProjectRecord;
    if (p == null) return;
    _nameCtrl.text = p.projectName;
    _clientCtrl.text = p.clientName;
    _addressCtrl.text = p.siteAddress;
    _areaCtrl.text = p.builtUpArea == 0 ? '' : p.builtUpArea.toString();
    _floorsCtrl.text = p.numberOfFloors == 0 ? '' : p.numberOfFloors.toString();
    _prefilled = true;
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _actionError = null;
    });

    final result = await appState.updateProject(widget.projectId, {
      'projectName': _nameCtrl.text.trim(),
      'clientName': _clientCtrl.text.trim(),
      'siteAddress': _addressCtrl.text.trim(),
      if (double.tryParse(_areaCtrl.text) != null) 'builtUpArea': double.parse(_areaCtrl.text),
      if (int.tryParse(_floorsCtrl.text) != null) 'numberOfFloors': int.parse(_floorsCtrl.text),
    });

    if (!mounted) return;
    setState(() => _saving = false);

    if (result != null) {
      setState(() => _actionError = result);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Project updated.')),
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete project?'),
        content: Text(
          'This will soft-delete "${_nameCtrl.text.trim().isEmpty ? 'this project' : _nameCtrl.text.trim()}". '
              'It can likely still be recovered on the backend, but it will disappear from your project list.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _deleting = true;
      _actionError = null;
    });

    final result = await appState.deleteProject(widget.projectId);

    if (!mounted) return;

    if (result != null) {
      setState(() {
        _deleting = false;
        _actionError = result;
      });
      return;
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    _prefillIfNeeded();
    final loading = appState.isLoadingProjects && appState.currentProjectRecord == null;
    final busy = _saving || _deleting;

    return Scaffold(
      appBar: AppBar(title: const Text('Project')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (appState.projectsError != null && appState.currentProjectRecord == null)
                _errorBox(appState.projectsError!),
              if (_actionError != null) _errorBox(_actionError!),

              _label('Project name'),
              TextField(
                controller: _nameCtrl,
                enabled: !busy,
                decoration: const InputDecoration(hintText: 'Project name'),
              ),
              const SizedBox(height: 16),
              _label('Client name'),
              TextField(
                controller: _clientCtrl,
                enabled: !busy,
                decoration: const InputDecoration(hintText: 'Client name'),
              ),
              const SizedBox(height: 16),
              _label('Site address'),
              TextField(
                controller: _addressCtrl,
                enabled: !busy,
                decoration: const InputDecoration(hintText: 'Site address'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Built-up area (sqft)'),
                        TextField(
                          controller: _areaCtrl,
                          enabled: !busy,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(hintText: '3200'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('No. of floors'),
                        TextField(
                          controller: _floorsCtrl,
                          enabled: !busy,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(hintText: '3'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: busy ? null : _save,
                child: _saving
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Save changes'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: busy ? null : _confirmDelete,
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.red),
                child: _deleting
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Delete project'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.4,
        color: AppColors.textMuted,
      ),
    ),
  );

  Widget _errorBox(String message) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: const Color(0xFFFDEEEC),
      border: Border.all(color: const Color(0xFFF3C6C0)),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(message, style: const TextStyle(color: AppColors.red, fontSize: 13)),
  );
}