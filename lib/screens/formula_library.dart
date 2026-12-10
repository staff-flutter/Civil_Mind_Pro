import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../app_state.dart';
import '../models/formula_category_model.dart';

class _C {
  static const navy = AppColors.navy;
  static const teal = AppColors.teal;
  static const muted = AppColors.inkMuted;
  static const faint = AppColors.inkFaint;
  static const line = AppColors.line;
  static const red = Color(0xFFC0432B);
}

BoxDecoration _card() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(14),
  border: Border.all(color: _C.line),
);

const _palette = [
  Color(0xFF2F7FC1), Color(0xFF8A5A3C), Color(0xFFC0432B), Color(0xFF1A8A9A),
  Color(0xFF4F6FD1), Color(0xFFD9822B), Color(0xFF2EA084), Color(0xFF6C5BC0),
  Color(0xFF5B6B85), Color(0xFF3F8FD1),
];

class FormulaLibraryPage extends StatefulWidget {
  const FormulaLibraryPage({super.key, required this.appState});
  final AppState appState;

  @override
  State<FormulaLibraryPage> createState() => _FormulaLibraryPageState();
}

class _FormulaLibraryPageState extends State<FormulaLibraryPage> {
  bool _busy = false;
  AppState get app => widget.appState;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => app.loadFormulaCategories());
  }

  String _code(FormulaCategoryRecord r) {
    final letters = (r.categoryKey ?? r.name).replaceAll(RegExp(r'[^A-Za-z]'), '').toUpperCase();
    return letters.isEmpty ? '—' : letters.padRight(4, '·').substring(0, 4);
  }

  Future<void> _run(Future<String?> Function() op, String ok) async {
    setState(() => _busy = true);
    final err = await op();
    if (!mounted) return;
    setState(() => _busy = false);
    final m = ScaffoldMessenger.maybeOf(context);
    m?.hideCurrentSnackBar();
    m?.showSnackBar(SnackBar(
      content: Text(err ?? ok),
      backgroundColor: err == null ? Colors.green : Colors.red,
    ));
  }

  Future<void> _editCategory([FormulaCategoryRecord? rec]) async {
    final body = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _CategoryDialog(rec: rec),
    );
    if (body == null || !mounted) return;
    if (rec == null) {
      await _run(() => app.createFormulaCategory(body), 'Category added');
    } else {
      await _run(() => app.updateFormulaCategory(rec.id, body), 'Category updated');
    }
  }

  Future<void> _confirmDeleteForever(FormulaCategoryRecord rec) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete permanently?'),
        content: Text('"${rec.name}" will be gone for good. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete forever'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _run(() => app.deleteFormulaCategory(rec.id), 'Category permanently deleted');
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(animation: app, builder: (context, _) => _page());
  }

  Widget _page() {
    final active = app.fcCategories;
    final inactive = app.fcInactive;
    final loading = app.isLoadingFc && active.isEmpty && inactive.isEmpty;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Formula library',
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _C.navy)),
                        const SizedBox(height: 2),
                        Text('${active.length} active · ${inactive.length} inactive categories',
                            style: const TextStyle(fontSize: 13, color: _C.muted)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Reload',
                    onPressed: _busy ? null : app.loadFormulaCategories,
                    icon: const Icon(Icons.refresh, color: _C.muted),
                  ),
                  FilledButton.icon(
                    onPressed: _busy ? null : () => _editCategory(),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add category'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _C.teal,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
              if (_busy) const Padding(padding: EdgeInsets.only(top: 10), child: LinearProgressIndicator()),
              if (app.fcError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(app.fcError!, style: const TextStyle(color: Colors.red, fontSize: 12.5)),
                ),
              const SizedBox(height: 16),
              if (loading)
                const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
              else if (active.isEmpty)
                _emptyState()
              else
                _grid(active),
              if (inactive.isNotEmpty) ...[
                const SizedBox(height: 24),
                const Text('Inactive categories',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _C.muted)),
                const SizedBox(height: 8),
                for (final r in inactive) _inactiveRow(r),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: _card(),
      child: Column(
        children: [
          const Icon(Icons.category_outlined, size: 40, color: _C.faint),
          const SizedBox(height: 10),
          const Text('No categories yet', style: TextStyle(fontWeight: FontWeight.w700, color: _C.navy)),
          const SizedBox(height: 4),
          const Text('Add one, or load the default formula library.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: _C.muted)),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _run(() => app.initFormulaLibrary(), 'Formula library initialized'),
            icon: const Icon(Icons.auto_awesome_outlined, size: 18),
            label: const Text('Initialize default library'),
          ),
        ],
      ),
    );
  }

  Widget _grid(List<FormulaCategoryRecord> list) {
    return LayoutBuilder(builder: (context, c) {
      const gap = 10.0;
      final w = (c.maxWidth - gap) / 2;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (var i = 0; i < list.length; i++) SizedBox(width: w, child: _categoryCard(list[i], i)),
        ],
      );
    });
  }

  Widget _categoryCard(FormulaCategoryRecord r, int i) {
    final modules = r.engineModules ?? '';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: _palette[i % _palette.length], borderRadius: BorderRadius.circular(6)),
                child: Text(_code(r),
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
              ),
              const Spacer(),
              SizedBox(
                width: 28,
                height: 28,
                child: PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  iconSize: 18,
                  icon: const Icon(Icons.more_vert, color: _C.muted),
                  onSelected: (v) {
                    if (v == 'edit') {
                      _editCategory(r);
                    } else {
                      _run(() => app.deactivateFormulaCategory(r.id), 'Category deactivated');
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'deactivate', child: Text('Deactivate')),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(r.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, height: 1.25, color: _C.navy)),
          if (modules.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(modules,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 10.5, color: _C.faint)),
          ],
        ],
      ),
    );
  }

  Widget _inactiveRow(FormulaCategoryRecord r) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
      decoration: _card(),
      child: Row(
        children: [
          Expanded(
            child: Text(r.name,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _C.muted)),
          ),
          TextButton(
            onPressed: _busy ? null : () => _run(() => app.recoverFormulaCategory(r.id), 'Category recovered'),
            child: const Text('Recover'),
          ),
          IconButton(
            tooltip: 'Delete forever',
            icon: const Icon(Icons.delete_forever_outlined, size: 20, color: _C.red),
            onPressed: _busy ? null : () => _confirmDeleteForever(r),
          ),
        ],
      ),
    );
  }
}

class _CategoryDialog extends StatefulWidget {
  final FormulaCategoryRecord? rec;
  const _CategoryDialog({this.rec});

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final _name = TextEditingController(text: widget.rec?.name ?? '');
  late final _key = TextEditingController(text: widget.rec?.categoryKey ?? '');
  late final _modules = TextEditingController(text: widget.rec?.engineModules ?? '');
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _key.dispose();
    _modules.dispose();
    super.dispose();
  }

  void _submit() {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Category name is required.');
      return;
    }
    String? v(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    final body = <String, dynamic>{
      'categoryName': _name.text.trim(),
      'categoryKey': v(_key),
      'engineModules': v(_modules),
    };
    if (widget.rec == null) body.removeWhere((k, val) => val == null);
    Navigator.pop(context, body);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.rec == null ? 'Add category' : 'Edit category', style: const TextStyle(fontSize: 16)),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                ),
              TextField(controller: _name, decoration: const InputDecoration(labelText: 'Category name')),
              const SizedBox(height: 12),
              TextField(
                controller: _key,
                decoration: const InputDecoration(labelText: 'Key (optional)', hintText: 'e.g. CONC'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _modules,
                decoration: const InputDecoration(labelText: 'Engine modules (optional)', hintText: 'e.g. concrete.js'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: _submit, child: Text(widget.rec == null ? 'Add' : 'Save')),
      ],
    );
  }
}