import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/material_item.dart';

class InactiveMaterialItemsPage extends StatefulWidget {
  final AppState appState;
  const InactiveMaterialItemsPage({super.key, required this.appState});

  @override
  State<InactiveMaterialItemsPage> createState() => _InactiveMaterialItemsPageState();
}

class _InactiveMaterialItemsPageState extends State<InactiveMaterialItemsPage> {
  AppState get appState => widget.appState;

  @override
  void initState() {
    super.initState();
    appState.fetchInactiveMaterialItems();
  }
  Future<void> _refresh() => Future.wait([
    appState.fetchInactiveMaterialItems(),
    // _categoryName() looks up names in both category lists,
    // so refresh them too to keep the subtitles accurate.
    appState.fetchMaterialCategories(),
    appState.fetchInactiveMaterialCategories(),
  ]);
  String _categoryName(String categoryId) {
    final match = appState.materialCategories.where((c) => c.id == categoryId);
    if (match.isNotEmpty) return match.first.categoryName;
    final inactive = appState.inactiveMaterialCategories.where((c) => c.id == categoryId);
    return inactive.isNotEmpty ? inactive.first.categoryName : categoryId;
  }

  Future<void> _recover(MaterialItem item) async {
    final error = await appState.recoverMaterialItem(item.id);
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _confirmHardDelete(MaterialItem item) async {
    final confirmCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final matches = confirmCtrl.text.trim() == item.productName;
          return AlertDialog(
            title: const Text('Permanently delete item?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('This permanently deletes "${item.productName}". This cannot be undone.'),
                const SizedBox(height: 14),
                Text('Type "${item.productName}" to confirm:',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                const SizedBox(height: 6),
                TextField(
                  controller: confirmCtrl,
                  onChanged: (_) => setDialogState(() {}),
                  decoration: const InputDecoration(hintText: 'Product name'),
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
      final error = await appState.hardDeleteMaterialItem(item.id);
      if (error != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Inactive Material Items')),
      body: AnimatedBuilder(
        animation: appState,
        builder: (context, _) {
          final items = appState.inactiveMaterialItems;

          Widget body;
          if (items.isEmpty) {
            body = ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 120),
                Center(child: Text('No inactive items.')),
              ],
            );
          } else {
            body = ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final item = items[i];
                return ListTile(
                  title: Text(item.productName),
                  subtitle: Text('${_categoryName(item.categoryId)}'
                      '${item.brand != null && item.brand!.isNotEmpty ? ' · ${item.brand}' : ''}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(onPressed: () => _recover(item), child: const Text('Recover')),
                      IconButton(
                        icon: const Icon(Icons.delete_forever_outlined, color: Colors.red, size: 20),
                        tooltip: 'Permanently delete',
                        onPressed: () => _confirmHardDelete(item),
                      ),
                    ],
                  ),
                );
              },
            );
          }

          return RefreshIndicator(onRefresh: _refresh, child: body);
        },
      ),
    );
  }
}