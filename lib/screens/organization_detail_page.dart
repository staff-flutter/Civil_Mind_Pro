import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';

class OrganizationDetailPage extends StatefulWidget {
  final AppState appState;
  final String organizationId;
  const OrganizationDetailPage({
    super.key,
    required this.appState,
    required this.organizationId,
  });

  @override
  State<OrganizationDetailPage> createState() => _OrganizationDetailPageState();
}

class _OrganizationDetailPageState extends State<OrganizationDetailPage> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  bool _saving = false;
  bool _deleting = false;
  String? _actionError;
  bool _prefilled = false;

  AppState get appState => widget.appState;

  @override
  void initState() {
    super.initState();
    appState.fetchOrganization(widget.organizationId);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _prefillIfNeeded() {
    if (_prefilled) return;
    final org = appState.currentOrganization;
    if (org == null) return;
    _nameCtrl.text = org.name;
    _emailCtrl.text = org.contactEmail ?? '';
    _phoneCtrl.text = org.phone ?? '';
    _prefilled = true;
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _actionError = null;
    });

    final result = await appState.updateOrganization(
      id: widget.organizationId,
      name: _nameCtrl.text.trim(),
      contactEmail: _emailCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() => _saving = false);

    if (result != null) {
      setState(() => _actionError = result);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Organization updated.')),
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete organization?'),
        content: Text(
          'This will permanently delete "${_nameCtrl.text.trim().isEmpty ? 'this organization' : _nameCtrl.text.trim()}". '
              'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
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

    final result = await appState.deleteOrganization(widget.organizationId);

    if (!mounted) return;

    if (result != null) {
      setState(() {
        _deleting = false;
        _actionError = result;
      });
      return;
    }

    Navigator.of(context).pop(); // back to the list
  }

  @override
  Widget build(BuildContext context) {
    _prefillIfNeeded();
    final loading = appState.isLoadingOrganizations && appState.currentOrganization == null;
    final busy = _saving || _deleting;

    return Scaffold(
      appBar: AppBar(title: const Text('Organization')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (appState.organizationsError != null && appState.currentOrganization == null)
                _errorBox(appState.organizationsError!),
              if (_actionError != null) _errorBox(_actionError!),

              _label('Organization name'),
              TextField(
                controller: _nameCtrl,
                enabled: !busy,
                decoration: const InputDecoration(hintText: 'Organization name'),
              ),
              const SizedBox(height: 16),
              _label('Contact email'),
              TextField(
                controller: _emailCtrl,
                enabled: !busy,
                decoration: const InputDecoration(hintText: 'contact@company.com'),
              ),
              const SizedBox(height: 16),
              _label('Phone'),
              TextField(
                controller: _phoneCtrl,
                enabled: !busy,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(hintText: 'Phone number'),
              ),
              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: busy ? null : _save,
                child: _saving
                    ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Text('Save changes'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: busy ? null : _confirmDelete,
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.red),
                child: _deleting
                    ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Text('Delete organization'),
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