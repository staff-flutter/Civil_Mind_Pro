import 'package:flutter/material.dart';

import '../app_state.dart';
import '../widgets/material_category.dart';

class ManageMaterialCategoriesPage extends StatefulWidget {
  final AppState appState;
  const ManageMaterialCategoriesPage({super.key, required this.appState});

  @override
  State<ManageMaterialCategoriesPage> createState() => _ManageMaterialCategoriesPageState();
}

class _ManageMaterialCategoriesPageState extends State<ManageMaterialCategoriesPage> {
  AppState get appState => widget.appState;

  @override
  void initState() {
    super.initState();
    appState.fetchMaterialCategories();
    appState.fetchInactiveMaterialCategories();
  }
  Future<void> _refresh() => Future.wait([
    appState.fetchMaterialCategories(),
    appState.fetchInactiveMaterialCategories(),
  ]);
  Future<void> _addOrEdit({MaterialCategory? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.categoryName ?? '');
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    String? error;
    bool saving = false;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> submit() async {
            if (nameCtrl.text.trim().isEmpty) {
              setDialogState(() => error = 'Category name is required.');
              return;
            }
            setDialogState(() {
              saving = true;
              error = null;
            });

            final result = existing == null
                ? await appState.createMaterialCategory(
              categoryName: nameCtrl.text.trim(),
              code: codeCtrl.text.trim().isEmpty ? null : codeCtrl.text.trim(),
              description: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
            )
                : await appState.updateMaterialCategory(existing.id, {
              'categoryName': nameCtrl.text.trim(),
              if (codeCtrl.text.trim().isNotEmpty) 'code': codeCtrl.text.trim(),
              if (descCtrl.text.trim().isNotEmpty) 'description': descCtrl.text.trim(),
            });

            if (result != null) {
              setDialogState(() {
                saving = false;
                error = result;
              });
              return;
            }
            if (context.mounted) Navigator.of(context).pop();
          }

          return AlertDialog(
            title: Text(existing == null ? 'Add category' : 'Edit category'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                  ),
                TextField(
                  controller: nameCtrl,
                  enabled: !saving,
                  decoration: const InputDecoration(labelText: 'Category name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: codeCtrl,
                  enabled: !saving,
                  decoration: const InputDecoration(labelText: 'Code (optional)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  enabled: !saving,
                  decoration: const InputDecoration(labelText: 'Description (optional)'),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: saving ? null : submit,
                child: saving
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmSoftDelete(MaterialCategory cat) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Deactivate category?'),
        content: Text('"${cat.categoryName}" will move to Inactive. You can recover it later.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Deactivate')),
        ],
      ),
    );
    if (confirmed == true) {
      final error = await appState.softDeleteMaterialCategory(cat.id);
      if (error != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      }
    }
  }

  Future<void> _confirmRecover(MaterialCategory cat) async {
    final error = await appState.recoverMaterialCategory(cat.id);
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  /// Hard delete is permanent and cascades to every material item under
  /// this category — this confirmation is deliberately heavier than the
  /// soft-delete one: it requires typing the category name, not just
  /// tapping a button, since a single misclick here can't be undone.
  Future<void> _confirmHardDelete(MaterialCategory cat) async {
    final confirmCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final matches = confirmCtrl.text.trim() == cat.categoryName;
          return AlertDialog(
            title: const Text('Permanently delete category?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'This permanently deletes "${cat.categoryName}" AND every material item under it. '
                      'This cannot be undone.',
                ),
                const SizedBox(height: 14),
                Text('Type "${cat.categoryName}" to confirm:',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                const SizedBox(height: 6),
                TextField(
                  controller: confirmCtrl,
                  onChanged: (_) => setDialogState(() {}),
                  decoration: const InputDecoration(hintText: 'Category name'),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
              TextButton(
                onPressed: matches ? () => Navigator.of(context).pop(true) : null,
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Permanently delete'),
              ),
            ],
          );
        },
      ),
    );

    if (confirmed == true) {
      final error = await appState.hardDeleteMaterialCategory(cat.id);
      if (error != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Manage Categories'),
          bottom: const TabBar(tabs: [Tab(text: 'Active'), Tab(text: 'Inactive')]),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _addOrEdit(),
          child: const Icon(Icons.add),
        ),
        body: AnimatedBuilder(
          animation: appState,
          builder: (context, _) => TabBarView(
            children: [_activeList(), _inactiveList()],
          ),
        ),
      ),
    );
  }

  Widget _activeList() {
    final cats = appState.materialCategories;

    Widget body;
    if (appState.isLoadingMaterialCategories && cats.isEmpty) {
      body = _scrollableMessage(const CircularProgressIndicator());
    } else if (appState.materialCategoriesError != null) {
      body = _scrollableMessage(
        Text(appState.materialCategoriesError!, style: const TextStyle(color: Colors.red)),
      );
    } else if (cats.isEmpty) {
      body = _scrollableMessage(const Text('No categories yet.'));
    } else {
      body = ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: cats.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final c = cats[i];
          return ListTile(
            title: Text(c.categoryName),
            subtitle: c.description != null && c.description!.isNotEmpty ? Text(c.description!) : null,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(icon: const Icon(Icons.edit_outlined, size: 20), onPressed: () => _addOrEdit(existing: c)),
                IconButton(
                  icon: const Icon(Icons.do_not_disturb_alt, size: 20),
                  tooltip: 'Deactivate',
                  onPressed: () => _confirmSoftDelete(c),
                ),
              ],
            ),
          );
        },
      );
    }

    return RefreshIndicator(onRefresh: _refresh, child: body);
  }

  Widget _inactiveList() {
    final cats = appState.inactiveMaterialCategories;

    Widget body;
    if (cats.isEmpty) {
      body = _scrollableMessage(const Text('No inactive categories.'));
    } else {
      body = ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: cats.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final c = cats[i];
          return ListTile(
            title: Text(c.categoryName),
            subtitle: const Text('Inactive', style: TextStyle(color: Colors.orange)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(onPressed: () => _confirmRecover(c), child: const Text('Recover')),
                IconButton(
                  icon: const Icon(Icons.delete_forever_outlined, size: 20, color: Colors.red),
                  tooltip: 'Permanently delete',
                  onPressed: () => _confirmHardDelete(c),
                ),
              ],
            ),
          );
        },
      );
    }

    return RefreshIndicator(onRefresh: _refresh, child: body);
  }

  Widget _scrollableMessage(Widget child) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    children: [
      const SizedBox(height: 120),
      Center(child: child),
    ],
  );}