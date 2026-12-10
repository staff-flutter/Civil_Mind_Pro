import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models/material_item.dart';
import 'inactive_material_item_page.dart';

import 'manage_material_category_page.dart';

// ─────────────────────────────────────────────────────────────────────────
// Light palette — scoped to this screen so it doesn't clobber your existing
// AppTheme/AppColors used elsewhere in the app.
// ─────────────────────────────────────────────────────────────────────────
class _RC {
  static const bg = Color(0xFFF7F8FA);
  static const cardBg = Colors.white;
  static const cardBorder = Color(0xFFE5E7EB);

  static const teal = Color(0xFF0F9D58);
  static const amber = Color(0xFFB45309);
  static const red = Color(0xFFDC2626);

  static const textPrimary = Color(0xFF111827);
  static const textSecondary = Color(0xFF6B7280);
  static const textFaint = Color(0xFF9CA3AF);
  static const pillBg = Color(0xFFF3F4F6);
}

class RateMasterScreen extends StatefulWidget {
  final AppState appState;
  const RateMasterScreen({super.key, required this.appState});

  @override
  State<RateMasterScreen> createState() => _RateMasterScreenState();
}

class _RateMasterScreenState extends State<RateMasterScreen> {
  String _query = '';
  String _categoryId = 'all'; // 'all', or a real category id

  AppState get appState => widget.appState;

  @override
  void initState() {
    super.initState();
    appState.fetchMaterialCategories();
    appState.fetchMaterialCategoriesDropdown();
    appState.fetchMaterialItems();
  }

  String _categoryName(String categoryId) {
    final match = appState.materialCategories.where((c) => c.id == categoryId);
    return match.isNotEmpty ? match.first.categoryName : '—';
  }
  Future<void> _refresh() async {
    await Future.wait([
      appState.fetchMaterialCategories(),
      appState.fetchMaterialCategoriesDropdown(),
      appState.fetchMaterialItems(),
      appState.fetchInactiveMaterialItems(),
    ]);
  }
  List<MaterialItem> get _filtered => appState.materialItems.where((item) {
    final matchesQuery = _query.isEmpty ||
        item.productName.toLowerCase().contains(_query.toLowerCase()) ||
        (item.brand ?? '').toLowerCase().contains(_query.toLowerCase());
    final matchesCategory = _categoryId == 'all' || item.categoryId == _categoryId;
    return matchesQuery && matchesCategory;
  }).toList();

  int _countFor(String categoryId) => categoryId == 'all'
      ? appState.materialItems.length
      : appState.materialItems.where((i) => i.categoryId == categoryId).length;

  int get _brandCount =>
      appState.materialItems.map((i) => i.brand ?? '').where((b) => b.isNotEmpty).toSet().length;

  void _openDetail(MaterialItem item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ItemDetailSheet(appState: appState, item: item),
    );
  }

  void _openManageCategories() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ManageMaterialCategoriesPage(appState: appState)),
    );
  }

  void _openInactiveItems() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => InactiveMaterialItemsPage(appState: appState)),
    );
  }

  Future<void> _addItem() async {
    final nameCtrl = TextEditingController();
    final brandCtrl = TextEditingController();
    final unitCtrl = TextEditingController();
    final rateCtrl = TextEditingController();
    final sourceCtrl = TextEditingController();
    final notesCtrl = TextEditingController();

    final categoryOptions = appState.materialCategoriesDropdown.isNotEmpty
        ? appState.materialCategoriesDropdown
        : appState.materialCategories;
    String? selectedCategoryId = categoryOptions.isNotEmpty ? categoryOptions.first.id : null;
    String? error;
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          Future<void> submit() async {
            if (nameCtrl.text.trim().isEmpty || unitCtrl.text.trim().isEmpty || selectedCategoryId == null) {
              setDialogState(() => error = 'Product name, unit, and category are required.');
              return;
            }
            setDialogState(() {
              saving = true;
              error = null;
            });
            final result = await appState.createMaterialItem(
              categoryId: selectedCategoryId!,
              productName: nameCtrl.text.trim(),
              brand: brandCtrl.text.trim().isEmpty ? null : brandCtrl.text.trim(),
              unit: unitCtrl.text.trim(),
              currentRate: double.tryParse(rateCtrl.text) ?? 0,
              source: sourceCtrl.text.trim().isEmpty ? null : sourceCtrl.text.trim(),
              notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
            );
            if (result != null) {
              setDialogState(() {
                saving = false;
                error = result;
              });
              return;
            }
            if (ctx.mounted) Navigator.pop(ctx);
          }

          return AlertDialog(
            backgroundColor: _RC.cardBg,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            title: const Text('Add material item', style: TextStyle(color: _RC.textPrimary)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(error!, style: const TextStyle(color: _RC.red, fontSize: 13)),
                    ),
                  if (categoryOptions.isEmpty)
                    const Text('No categories yet — add one from "Manage categories" first.',
                        style: TextStyle(color: _RC.amber, fontSize: 12))
                  else
                    DropdownButtonFormField<String>(
                      value: selectedCategoryId,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: categoryOptions
                          .map((c) => DropdownMenuItem(value: c.id, child: Text(c.categoryName)))
                          .toList(),
                      onChanged: saving ? null : (v) => setDialogState(() => selectedCategoryId = v),
                    ),
                  const SizedBox(height: 10),
                  _field(nameCtrl, 'Product name', enabled: !saving),
                  const SizedBox(height: 10),
                  _field(brandCtrl, 'Brand (optional)', enabled: !saving),
                  const SizedBox(height: 10),
                  _field(unitCtrl, 'Unit (e.g. bag, kg, sqft)', enabled: !saving),
                  const SizedBox(height: 10),
                  _field(rateCtrl, 'Current rate (INR)', keyboard: TextInputType.number, enabled: !saving),
                  const SizedBox(height: 10),
                  _field(sourceCtrl, 'Source (optional)', enabled: !saving),
                  const SizedBox(height: 10),
                  _field(notesCtrl, 'Notes (optional)', enabled: !saving),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: saving ? null : () => Navigator.pop(ctx), child: const Text('Cancel')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: _RC.teal, foregroundColor: Colors.white),
                onPressed: saving ? null : submit,
                child: saving
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Add'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label, {TextInputType? keyboard, bool enabled = true}) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboard,
      enabled: enabled,
      style: const TextStyle(color: _RC.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: _RC.textSecondary),
        enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: _RC.cardBorder)),
        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: _RC.teal)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final filtered = _filtered;
        return Scaffold(
          backgroundColor: _RC.bg,
          body: SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                if (appState.materialItemsError != null) _buildErrorBanner(appState.materialItemsError!),
                _buildStatsRow(),
                _buildCategoryTabs(),
                _buildListHeader(filtered.length),
                Expanded(
                  child: RefreshIndicator(
                    color: _RC.teal,
                    onRefresh: _refresh,
                    child: appState.isLoadingMaterialItems && appState.materialItems.isEmpty
                        ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 120),
                        Center(child: CircularProgressIndicator()),
                      ],
                    )
                        : filtered.isEmpty
                        ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 120),
                        Center(
                          child: Text('No materials match this search',
                              style: TextStyle(color: _RC.textFaint)),
                        ),
                      ],
                    )
                        : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) => _ItemRow(
                        item: filtered[i],
                        categoryName: _categoryName(filtered[i].categoryId),
                        onTap: () => _openDetail(filtered[i]),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFDECEC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFF3B7B7)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, size: 16, color: _RC.red),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: const TextStyle(color: _RC.red, fontSize: 12.5))),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: _RC.teal, borderRadius: BorderRadius.circular(9)),
            child: const Icon(Icons.layers_rounded, size: 18, color: Colors.white),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text('Rate Master',
                style: TextStyle(color: _RC.textPrimary, fontSize: 16, fontWeight: FontWeight.w800)),
          ),
          IconButton(
            tooltip: 'Inactive items',
            onPressed: _openInactiveItems,
            icon: const Icon(Icons.archive_outlined, color: _RC.textPrimary),
          ),
          IconButton(
            tooltip: 'Manage categories',
            onPressed: _openManageCategories,
            icon: const Icon(Icons.category_outlined, color: _RC.textPrimary),
          ),
          IconButton(
            onPressed: () async {
              final q = await showSearch<String?>(
                context: context,
                delegate: _ItemSearchDelegate(initial: _query),
              );
              if (q != null) setState(() => _query = q);
            },
            icon: const Icon(Icons.search_rounded, color: _RC.textPrimary),
          ),
          Container(
            decoration: BoxDecoration(color: _RC.teal, borderRadius: BorderRadius.circular(10)),
            child: IconButton(onPressed: _addItem, icon: const Icon(Icons.add_rounded, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: [
          Expanded(child: _statCard('${appState.materialItems.length}', 'Materials')),
          const SizedBox(width: 8),
          Expanded(child: _statCard('$_brandCount', 'Brands')),
          const SizedBox(width: 8),
          Expanded(child: _statCard('${appState.materialCategories.length}', 'Categories')),
          const SizedBox(width: 8),
          Expanded(child: _statCard('${appState.inactiveMaterialItems.length}', 'Inactive')),
        ],
      ),
    );
  }

  Widget _statCard(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: _RC.cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _RC.cardBorder),
      ),
      child: Column(
        children: [
          Text(value, style: const TextStyle(color: _RC.textPrimary, fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: _RC.textFaint, fontSize: 10.5)),
        ],
      ),
    );
  }

  Widget _buildCategoryTabs() {
    final cats = appState.materialCategories;
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _categoryChip('all', 'All ${_countFor('all')}'),
          for (final c in cats) ...[
            const SizedBox(width: 8),
            _categoryChip(c.id, '${c.categoryName} ${_countFor(c.id)}'),
          ],
        ],
      ),
    );
  }

  Widget _categoryChip(String id, String label) {
    final selected = id == _categoryId;
    return GestureDetector(
      onTap: () => setState(() => _categoryId = id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? _RC.teal : _RC.pillBg,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : _RC.textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildListHeader(int shown) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Text('RATE MASTER · $shown SHOWN',
          style: const TextStyle(
              color: _RC.textFaint, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.4)),
    );
  }
}

class _ItemSearchDelegate extends SearchDelegate<String?> {
  _ItemSearchDelegate({String initial = ''}) {
    query = initial;
  }

  @override
  List<Widget>? buildActions(BuildContext context) =>
      [IconButton(icon: const Icon(Icons.clear), onPressed: () => query = '')];

  @override
  Widget buildLeading(BuildContext context) =>
      IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => close(context, query));

  @override
  Widget buildResults(BuildContext context) {
    close(context, query);
    return const SizedBox.shrink();
  }

  @override
  Widget buildSuggestions(BuildContext context) => const SizedBox.shrink();
}

class _ItemRow extends StatelessWidget {
  final MaterialItem item;
  final String categoryName;
  final VoidCallback onTap;
  const _ItemRow({required this.item, required this.categoryName, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: _RC.cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _RC.cardBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.productName,
                      style: const TextStyle(color: _RC.textPrimary, fontSize: 14.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(
                    '$categoryName${item.brand != null && item.brand!.isNotEmpty ? ' · ${item.brand}' : ''} · ${item.unit}',
                    style: const TextStyle(color: _RC.textSecondary, fontSize: 11.5),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (item.source != null && item.source!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(item.source!, style: const TextStyle(color: _RC.textFaint, fontSize: 10.5)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('₹${item.currentRate.toStringAsFixed(0)}',
                    style: const TextStyle(color: _RC.textPrimary, fontSize: 16, fontWeight: FontWeight.w800)),
                if (item.status != null && item.status!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: _RC.pillBg, borderRadius: BorderRadius.circular(10)),
                    child: Text(item.status!,
                        style: const TextStyle(color: _RC.textSecondary, fontSize: 10, fontWeight: FontWeight.w700)),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Simplified detail sheet — real fields only (no trend, no brand
/// comparison, no landed-cost/GST breakdown, since the Material Item API
/// doesn't provide any of that).
class _ItemDetailSheet extends StatefulWidget {
  final AppState appState;
  final MaterialItem item;
  const _ItemDetailSheet({required this.appState, required this.item});

  @override
  State<_ItemDetailSheet> createState() => _ItemDetailSheetState();
}

class _ItemDetailSheetState extends State<_ItemDetailSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _brandCtrl;
  late final TextEditingController _unitCtrl;
  late final TextEditingController _rateCtrl;
  late final TextEditingController _sourceCtrl;
  late final TextEditingController _notesCtrl;
  bool _saving = false;
  bool _deleting = false;
  String? _error;

  AppState get appState => widget.appState;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.item.productName);
    _brandCtrl = TextEditingController(text: widget.item.brand ?? '');
    _unitCtrl = TextEditingController(text: widget.item.unit);
    _rateCtrl = TextEditingController(text: widget.item.currentRate.toStringAsFixed(2));
    _sourceCtrl = TextEditingController(text: widget.item.source ?? '');
    _notesCtrl = TextEditingController(text: widget.item.notes ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _brandCtrl.dispose();
    _unitCtrl.dispose();
    _rateCtrl.dispose();
    _sourceCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await appState.updateMaterialItem(widget.item.id, {
      'productName': _nameCtrl.text.trim(),
      'brand': _brandCtrl.text.trim(),
      'unit': _unitCtrl.text.trim(),
      'currentRate': double.tryParse(_rateCtrl.text) ?? widget.item.currentRate,
      'source': _sourceCtrl.text.trim(),
      'notes': _notesCtrl.text.trim(),
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (result != null) {
      setState(() => _error = result);
      return;
    }
    Navigator.pop(context);
  }

  Future<void> _deactivate() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Deactivate item?'),
        content: Text('"${widget.item.productName}" will move to Inactive. You can recover it later.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Deactivate')),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() {
      _deleting = true;
      _error = null;
    });
    final result = await appState.softDeleteMaterialItem(widget.item.id);
    if (!mounted) return;
    if (result != null) {
      setState(() {
        _deleting = false;
        _error = result;
      });
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final busy = _saving || _deleting;
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10),
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: const Color(0xFFD1D5DB), borderRadius: BorderRadius.circular(2)),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(widget.item.productName,
                          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 16),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(_error!, style: const TextStyle(color: _RC.red, fontSize: 13)),
                        ),
                      _labeledField('Product name', _nameCtrl, enabled: !busy),
                      const SizedBox(height: 12),
                      _labeledField('Brand', _brandCtrl, enabled: !busy),
                      const SizedBox(height: 12),
                      _labeledField('Unit', _unitCtrl, enabled: !busy),
                      const SizedBox(height: 12),
                      _labeledField('Current rate (INR)', _rateCtrl,
                          keyboard: TextInputType.number, enabled: !busy),
                      const SizedBox(height: 12),
                      _labeledField('Source', _sourceCtrl, enabled: !busy),
                      const SizedBox(height: 12),
                      _labeledField('Notes', _notesCtrl, enabled: !busy, maxLines: 3),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: busy ? null : _save,
                        style: ElevatedButton.styleFrom(backgroundColor: _RC.teal, foregroundColor: Colors.white),
                        child: _saving
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Save changes'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: busy ? null : _deactivate,
                        style: OutlinedButton.styleFrom(foregroundColor: _RC.red),
                        child: _deleting
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Deactivate item'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _labeledField(String label, TextEditingController ctrl,
      {TextInputType? keyboard, bool enabled = true, int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.4, color: _RC.textFaint)),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: keyboard,
          enabled: enabled,
          maxLines: maxLines,
        ),
      ],
    );
  }
}