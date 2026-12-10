import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../models/rate_master_model.dart';
import '../theme/app_theme.dart';

// TODO: replace these with the exact values of your backend enums
// (RATE_MASTER_UNITS / RATE_MASTER_STATUS / RATE_MASTER_CONFIDENCE).
// A wrong value comes back as a 400 with the backend's message.
const _units = ['sqft', 'sqm', 'cft', 'cum', 'rft', 'rm', 'nos', 'point', 'kg', 'ltr', 'day'];
const _statuses = ['PROPOSED', 'VERIFIED', 'APPROVED'];
const _confidences = ['SOURCE', 'RESEARCH', 'DERIVED'];

String _label(String s) => s.isEmpty ? s : s[0] + s.substring(1).toLowerCase();

String _rupees(double? v) {
  if (v == null) return '—';
  final whole = v == v.roundToDouble();
  final s = whole ? v.toInt().toString() : v.toStringAsFixed(2);
  final parts = s.split('.');
  final n = parts[0];
  String grouped;
  if (n.length <= 3) {
    grouped = n;
  } else {
    final head = n.substring(0, n.length - 3);
    final buf = StringBuffer();
    for (var i = 0; i < head.length; i++) {
      if (i > 0 && (head.length - i) % 2 == 0) buf.write(',');
      buf.write(head[i]);
    }
    grouped = '$buf,${n.substring(n.length - 3)}';
  }
  return '₹$grouped${parts.length > 1 ? '.${parts[1]}' : ''}';
}

class RateCardView extends StatefulWidget {
  final AppState appState;
  const RateCardView({super.key, required this.appState});

  @override
  State<RateCardView> createState() => _RateCardViewState();
}

class _RateCardViewState extends State<RateCardView> {
  AppState get app => widget.appState;

  final _searchCtrl = TextEditingController();
  String _query = '';
  String? _categoryId;
  String? _confidence;
  bool _showInactive = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => app.loadRateMaster());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg, {bool error = false}) {
    final m = ScaffoldMessenger.maybeOf(context);
    m?.hideCurrentSnackBar();
    m?.showSnackBar(SnackBar(content: Text(msg), backgroundColor: error ? Colors.red : Colors.green));
  }

  Future<void> _run(Future<String?> Function() op, String okMsg) async {
    setState(() => _busy = true);
    final err = await op();
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? okMsg, error: err != null);
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  String _categoryName(RateMasterItem i) {
    if (i.categoryName != null && i.categoryName!.isNotEmpty) return i.categoryName!;
    for (final c in [...app.rmCategories, ...app.rmInactiveCategories]) {
      if (c.id == i.categoryId) return c.name;
    }
    return i.sourceCategory.isNotEmpty ? i.sourceCategory : 'Uncategorised';
  }

  List<RateMasterItem> get _filtered {
    final words = _query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final source = _showInactive ? app.rmInactiveItems : app.rmItems;
    return source.where((r) {
      if (_categoryId != null && r.categoryId != _categoryId) return false;
      if (_confidence != null && r.confidence != _confidence) return false;
      if (words.isEmpty) return true;
      final hay = '${r.service} ${_categoryName(r)} ${r.spec} ${r.unit ?? ''} ${r.refNo ?? ''}'.toLowerCase();
      return words.every(hay.contains);
    }).toList();
  }

  bool get _hasFilters => _query.isNotEmpty || _categoryId != null || _confidence != null;

  void _reset() => setState(() {
    _query = '';
    _categoryId = null;
    _confidence = null;
    _searchCtrl.clear();
  });
  Future<void> _refresh() => app.loadRateMaster(silent: true);
  // ───────── actions ─────────

  Future<void> _addOrEdit([RateMasterItem? item]) async {
    if (app.rmCategories.isEmpty) {
      _snack('Add or initialize categories first (Categories button).', error: true);
      return;
    }
    final result = await showDialog<_ItemFormResult>(
      context: context,
      builder: (_) => _ItemDialog(categories: app.rmCategories, item: item, initialCategory: _categoryId),
    );
    if (result == null || !mounted) return;
    if (item == null) {
      await _run(() => app.createRmItem(result.body, imagePath: result.imagePath, imageName: result.imageName),
          'Rate item added');
    } else {
      await _run(() => app.updateRmItem(item.id, result.body, imagePath: result.imagePath, imageName: result.imageName),
          'Rate item updated');
    }
  }

  Future<void> _deactivate(RateMasterItem i) async {
    if (!await _confirm('Deactivate rate?', '"${i.service}" moves to Inactive and can be recovered.', 'Deactivate')) {
      return;
    }
    await _run(() => app.deactivateRmItem(i.id), 'Rate deactivated');
  }

  Future<void> _deleteForever(RateMasterItem i) async {
    if (!await _confirm('Delete permanently?', '"${i.service}" will be gone for good. This cannot be undone.',
        'Delete forever')) {
      return;
    }
    await _run(() => app.deleteRmItem(i.id), 'Rate permanently deleted');
  }

  void _openCategories() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _CategoriesSheet(app: app),
    );
  }

  void _exportCsv(List<RateMasterItem> rows) {
    String q(Object? v) => '"${(v ?? '').toString().replaceAll('"', '""')}"';
    final b = StringBuffer()
      ..writeln(['Ref', 'Category', 'Service', 'Unit', 'Rate', 'Market Low', 'Market High', 'Confidence', 'Status', 'Specification']
          .map(q)
          .join(','));
    for (final r in rows) {
      b.writeln([r.refNo, _categoryName(r), r.service, r.unit, r.vl, r.low, r.high, r.confidence, r.status, r.spec]
          .map(q)
          .join(','));
    }
    final csv = b.toString();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Export CSV'),
        content: SizedBox(
          width: double.maxFinite,
          height: 280,
          child: SingleChildScrollView(
            child: SelectableText(csv, style: const TextStyle(fontFamily: 'monospace', fontSize: 11)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.teal),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: csv));
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) _snack('CSV copied');
            },
            child: const Text('Copy CSV'),
          ),
        ],
      ),
    );
  }

  // ───────── build ─────────

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final rows = _filtered;
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: RefreshIndicator(
              color: AppColors.teal,
              onRefresh: _refresh,
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _header(rows),
                          const SizedBox(height: 16),
                          _SummaryStrip(
                            total: app.rmItems.length,
                            categories: app.rmCategories.length,
                            inactive: app.rmInactiveItems.length,
                          ),
                          const SizedBox(height: 16),
                          _searchField(),
                          const SizedBox(height: 12),
                          _categoryChips(),
                          const SizedBox(height: 8),
                          _confidenceChips(),
                          const SizedBox(height: 14),
                          if (_busy) const Padding(padding: EdgeInsets.only(bottom: 10), child: LinearProgressIndicator()),
                          if (app.rmError != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Text(app.rmError!, style: const TextStyle(color: Colors.red, fontSize: 12.5)),
                            ),
                          Row(
                            children: [
                              Text(
                                'Showing ${rows.length} of ${_showInactive ? app.rmInactiveItems.length : app.rmItems.length} services',
                                style: const TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
                              ),
                              const Spacer(),
                              if (_hasFilters)
                                GestureDetector(
                                  onTap: _reset,
                                  child: const Text('Clear filters',
                                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.teal)),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  ),
                  if (app.isLoadingRm && app.rmItems.isEmpty && app.rmInactiveItems.isEmpty)
                    const SliverToBoxAdapter(
                        child: Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator())))
                  else if (rows.isEmpty)
                    SliverToBoxAdapter(
                      child: _EmptyState(
                        message: (_showInactive ? app.rmInactiveItems : app.rmItems).isEmpty
                            ? (_showInactive ? 'No inactive rates' : 'No rates added yet')
                            : 'No services match your search',
                        onClear: _reset,
                        showClear: _hasFilters,
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                      sliver: SliverList.separated(
                        itemCount: rows.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => _RateCard(
                          key: ValueKey(rows[i].id),
                          item: rows[i],
                          categoryName: _categoryName(rows[i]),
                          inactive: _showInactive,
                          busy: _busy,
                          onEdit: () => _addOrEdit(rows[i]),
                          onDeactivate: () => _deactivate(rows[i]),
                          onRecover: () => _run(() => app.recoverRmItem(rows[i].id), 'Rate recovered'),
                          onDelete: () => _deleteForever(rows[i]),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _header(List<RateMasterItem> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Master Rate Card',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.navy)),
        const SizedBox(height: 2),
        const Text('Master rates for civil & interior work',
            style: TextStyle(fontSize: 13, color: AppColors.inkMuted, height: 1.3)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: _busy ? null : () => _addOrEdit(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add rate'),
              style: FilledButton.styleFrom(backgroundColor: AppColors.teal),
            ),
            OutlinedButton.icon(
              onPressed: _openCategories,
              icon: const Icon(Icons.category_outlined, size: 18),
              label: const Text('Categories'),
            ),
            OutlinedButton.icon(
              onPressed: () => setState(() => _showInactive = !_showInactive),
              icon: Icon(_showInactive ? Icons.visibility_outlined : Icons.archive_outlined, size: 18),
              label: Text(_showInactive ? 'Show active' : 'Inactive (${app.rmInactiveItems.length})'),
            ),
            OutlinedButton.icon(
              onPressed: () => _exportCsv(rows),
              icon: const Icon(Icons.file_download_outlined, size: 18),
              label: const Text('Export'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _searchField() {
    OutlineInputBorder border(Color c) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c));
    return TextField(
      controller: _searchCtrl,
      onChanged: (v) => setState(() => _query = v),
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        hintText: 'Search service, category or spec',
        hintStyle: const TextStyle(color: AppColors.inkFaint, fontSize: 14),
        prefixIcon: const Icon(Icons.search, size: 20, color: AppColors.inkFaint),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(
          icon: const Icon(Icons.close, size: 18),
          onPressed: () => setState(() {
            _query = '';
            _searchCtrl.clear();
          }),
        ),
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: border(AppColors.line),
        enabledBorder: border(AppColors.line),
        focusedBorder: border(AppColors.teal),
      ),
    );
  }

  Widget _categoryChips() {
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _Chip(label: 'All', selected: _categoryId == null, onTap: () => setState(() => _categoryId = null)),
          for (final c in app.rmCategories)
            _Chip(label: c.name, selected: _categoryId == c.id, onTap: () => setState(() => _categoryId = c.id)),
        ],
      ),
    );
  }

  Widget _confidenceChips() {
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          const Padding(
            padding: EdgeInsets.only(right: 8),
            child: Center(child: Text('Basis:', style: TextStyle(fontSize: 12, color: AppColors.inkFaint))),
          ),
          _Chip(label: 'Any', selected: _confidence == null, small: true, onTap: () => setState(() => _confidence = null)),
          for (final c in _confidences)
            _Chip(label: _label(c), selected: _confidence == c, small: true, onTap: () => setState(() => _confidence = c)),
        ],
      ),
    );
  }
}

// ═════════════════════════ Widgets ═════════════════════════

class _SummaryStrip extends StatelessWidget {
  final int total, categories, inactive;
  const _SummaryStrip({required this.total, required this.categories, required this.inactive});

  Widget _stat(String v, String l) => Expanded(
    child: Column(
      children: [
        Text(v, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(l, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    ),
  );

  Widget _div() => Container(width: 1, height: 30, color: Colors.white24);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [AppColors.navy, AppColors.teal]),
      ),
      child: Column(
        children: [
          Row(children: [_stat('$total', 'Services'), _div(), _stat('$categories', 'Categories'), _div(), _stat('$inactive', 'Inactive')]),
          const SizedBox(height: 12),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 14, color: Colors.white70),
                SizedBox(width: 6),
                Expanded(
                  child: Text('All rates exclude GST.',
                      style: TextStyle(color: Colors.white70, fontSize: 11.5, height: 1.3)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected, small;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.selected, required this.onTap, this.small = false});

  @override
  Widget build(BuildContext context) {
    final onColor = small ? AppColors.teal : AppColors.navy;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        selectedColor: onColor,
        backgroundColor: Colors.white,
        side: BorderSide(color: selected ? onColor : AppColors.line),
        visualDensity: small ? VisualDensity.compact : VisualDensity.standard,
        labelStyle: TextStyle(
          fontSize: small ? 12 : 12.5,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : AppColors.inkMuted,
        ),
      ),
    );
  }
}

class _RateCard extends StatefulWidget {
  final RateMasterItem item;
  final String categoryName;
  final bool inactive, busy;
  final VoidCallback onEdit, onDeactivate, onRecover, onDelete;
  const _RateCard({
    super.key,
    required this.item,
    required this.categoryName,
    required this.inactive,
    required this.busy,
    required this.onEdit,
    required this.onDeactivate,
    required this.onRecover,
    required this.onDelete,
  });

  @override
  State<_RateCard> createState() => _RateCardState();
}

class _RateCardState extends State<_RateCard> {
  bool _open = false;

  Widget _detail(String label, String value) => value.trim().isEmpty
      ? const SizedBox.shrink()
      : Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.navy)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final r = widget.item;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _open = !_open),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if ((r.imageUrl ?? '').isNotEmpty) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(r.imageUrl!, width: 48, height: 48, fit: BoxFit.cover,
                          errorBuilder: (_, e, __) {
                            debugPrint('Rate image failed "${r.imageUrl}": $e');
                            return Container(
                                width: 48, height: 48, color: AppColors.tealSoft,
                                child: const Icon(Icons.image_not_supported_outlined, size: 20, color: AppColors.inkFaint));
                          }),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.service,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.navy, height: 1.25)),
                        if ((r.refNo ?? '').isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(r.refNo!, style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(_rupees(r.vl),
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.teal)),
                      if ((r.unit ?? '').isNotEmpty)
                        Text('per ${r.unit}', style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _Tag(widget.categoryName, bg: AppColors.tealSoft, fg: AppColors.navy),
                  _confidenceTag(r.confidence),
                  _Tag(_label(r.status), bg: const Color(0xFFF1F3F6), fg: AppColors.inkMuted),
                ],
              ),
              if (r.low != null && r.high != null) ...[
                const SizedBox(height: 14),
                _RangeBar(low: r.low!, high: r.high!, sell: r.vl),
              ],
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: _open
                    ? Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Divider(height: 1, color: AppColors.line),
                      const SizedBox(height: 12),
                      _detail("What's included", r.spec),
                      _detail('Crew', r.crew),
                      _detail('Productivity', r.productivity),
                      _detail('Basis', r.basis),
                      _detail('Source', r.sourceUrl),
                      _detail('Notes', r.notes),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.inactive
                            ? [
                          FilledButton(
                              onPressed: widget.busy ? null : widget.onRecover,
                              style: FilledButton.styleFrom(backgroundColor: AppColors.teal),
                              child: const Text('Recover')),
                          OutlinedButton(
                              onPressed: widget.busy ? null : widget.onDelete,
                              style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                              child: const Text('Delete forever')),
                        ]
                            : [
                          OutlinedButton.icon(
                              onPressed: widget.busy ? null : widget.onEdit,
                              icon: const Icon(Icons.edit_outlined, size: 16),
                              label: const Text('Edit')),
                          OutlinedButton.icon(
                              onPressed: widget.busy ? null : widget.onDeactivate,
                              icon: const Icon(Icons.archive_outlined, size: 16),
                              label: const Text('Deactivate'),
                              style: OutlinedButton.styleFrom(foregroundColor: Colors.red)),
                        ],
                      ),
                    ],
                  ),
                )
                    : const SizedBox(width: double.infinity),
              ),
              const SizedBox(height: 6),
              Center(
                child: Icon(_open ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, size: 20, color: AppColors.inkFaint),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _confidenceTag(String c) {
    switch (c) {
      case 'SOURCE':
        return _Tag(_label(c), bg: AppColors.greenSoft, fg: AppColors.green);
      case 'RESEARCH':
        return _Tag(_label(c), bg: const Color(0xFFECE7FA), fg: const Color(0xFF5B3FB5));
      default:
        return _Tag(_label(c), bg: AppColors.amberSoft, fg: AppColors.amber);
    }
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color bg, fg;
  const _Tag(this.text, {required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
    child: Text(text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg)),
  );
}

class _RangeBar extends StatelessWidget {
  final double low, high;
  final double? sell;
  const _RangeBar({required this.low, required this.high, required this.sell});

  @override
  Widget build(BuildContext context) {
    final span = high - low;
    final pos = (sell == null || span <= 0) ? 0.5 : ((sell! - low) / span).clamp(0.0, 1.0);
    return Column(
      children: [
        SizedBox(
          height: 16,
          child: LayoutBuilder(builder: (context, c) {
            const dot = 14.0;
            final left = (c.maxWidth - dot) * pos;
            return Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(height: 6, decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(3))),
                if (sell != null)
                  Positioned(
                    left: left,
                    child: Container(
                      width: dot,
                      height: dot,
                      decoration: BoxDecoration(
                        color: AppColors.teal,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            );
          }),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Market low ${_rupees(low)}', style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted)),
            Text('Market high ${_rupees(high)}', style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted)),
          ],
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String message;
  final VoidCallback onClear;
  final bool showClear;
  const _EmptyState({required this.message, required this.onClear, required this.showClear});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          const Icon(Icons.search_off_rounded, size: 44, color: AppColors.inkFaint),
          const SizedBox(height: 10),
          Text(message, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
          if (showClear) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onClear, child: const Text('Clear filters')),
          ],
        ],
      ),
    );
  }
}

// ═════════════════════════ Add / edit item dialog ═════════════════════════

class _ItemFormResult {
  final Map<String, dynamic> body;
  final String? imagePath, imageName;
  _ItemFormResult(this.body, this.imagePath, this.imageName);
}

class _ItemDialog extends StatefulWidget {
  final List<RateMasterCategory> categories;
  final RateMasterItem? item;
  final String? initialCategory;
  const _ItemDialog({required this.categories, this.item, this.initialCategory});

  @override
  State<_ItemDialog> createState() => _ItemDialogState();
}

class _ItemDialogState extends State<_ItemDialog> {
  RateMasterItem? get it => widget.item;
  late final _service = TextEditingController(text: it?.service ?? '');
  late final _vl = TextEditingController(text: it?.vl?.toString() ?? '');
  late final _low = TextEditingController(text: it?.low?.toString() ?? '');
  late final _high = TextEditingController(text: it?.high?.toString() ?? '');
  late final _spec = TextEditingController(text: it?.spec ?? '');
  late final _crew = TextEditingController(text: it?.crew ?? '');
  late final _productivity = TextEditingController(text: it?.productivity ?? '');
  late final _notes = TextEditingController(text: it?.notes ?? '');
  late final _basis = TextEditingController(text: it?.basis ?? '');
  late final _sourceUrl = TextEditingController(text: it?.sourceUrl ?? '');
  late String? _categoryId = widget.categories.any((c) => c.id == it?.categoryId)
      ? it!.categoryId
      : (widget.categories.any((c) => c.id == widget.initialCategory)
      ? widget.initialCategory
      : widget.categories.first.id);
  late String? _unit = it?.unit;
  late String _status = it?.status ?? _statuses.first;
  late String _confidence = it?.confidence ?? 'DERIVED';
  String? _imagePath, _imageName, _error;

  @override
  void dispose() {
    for (final c in [_service, _vl, _low, _high, _spec, _crew, _productivity, _notes, _basis, _sourceUrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.image, withData: false);
    final f = r?.files.single;
    if (f == null || f.path == null) return;
    setState(() {
      _imagePath = f.path;
      _imageName = f.name;
    });
  }

  void _submit() {
    if (_service.text.trim().isEmpty) {
      setState(() => _error = 'Service name is required.');
      return;
    }
    double? n(TextEditingController c) => double.tryParse(c.text.trim());
    for (final c in [_vl, _low, _high]) {
      if (c.text.trim().isNotEmpty && n(c) == null) {
        setState(() => _error = 'Rates must be numbers.');
        return;
      }
    }
    final editing = it != null;
    String? s(TextEditingController c) {
      final t = c.text.trim();
      return t.isEmpty ? (editing ? null : null) : t;
    }

    final body = <String, dynamic>{
      'categoryId': _categoryId,
      'service': _service.text.trim(),
      'unit': _unit,
      'vl': n(_vl),
      'low': n(_low),
      'high': n(_high),
      'spec': s(_spec),
      'crew': s(_crew),
      'productivity': s(_productivity),
      'notes': s(_notes),
      'status': _status,
      'basis': s(_basis),
      'sourceUrl': s(_sourceUrl),
      'confidence': _confidence,
    };
    // On create, drop empty values so backend defaults apply.
    if (!editing) body.removeWhere((k, v) => v == null);
    Navigator.pop(context, _ItemFormResult(body, _imagePath, _imageName));
  }

  Widget _tf(String label, TextEditingController c, {int lines = 1, bool number = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: c,
      minLines: lines,
      maxLines: lines,
      keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null,
      decoration: InputDecoration(labelText: label),
    ),
  );

  Widget _dd(String label, String? value, List<String> options, ValueChanged<String?> onChanged,
      {String Function(String)? labelOf}) {
    final opts = {...options, if (value != null) value}.toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: opts.map((o) => DropdownMenuItem(value: o, child: Text(labelOf?.call(o) ?? o))).toList(),
        onChanged: onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(it == null ? 'Add rate' : 'Edit rate', style: const TextStyle(fontSize: 16)),
      content: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 440, maxHeight: MediaQuery.of(context).size.height * 0.7),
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
              DropdownButtonFormField<String>(
                value: _categoryId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Category'),
                items: widget.categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                onChanged: (v) => setState(() => _categoryId = v),
              ),
              const SizedBox(height: 12),
              _tf('Service', _service),
              _dd('Unit', _unit, _units, (v) => setState(() => _unit = v)),
              Row(
                children: [
                  Expanded(child: _tf('Rate (₹)', _vl, number: true)),
                  const SizedBox(width: 8),
                  Expanded(child: _tf('Market low', _low, number: true)),
                  const SizedBox(width: 8),
                  Expanded(child: _tf('Market high', _high, number: true)),
                ],
              ),
              _tf("What's included (spec)", _spec, lines: 3),
              _tf('Crew', _crew),
              _tf('Productivity', _productivity),
              _dd('Status', _status, _statuses, (v) => setState(() => _status = v ?? _status), labelOf: _label),
              _dd('Confidence', _confidence, _confidences, (v) => setState(() => _confidence = v ?? _confidence),
                  labelOf: _label),
              _tf('Basis', _basis),
              _tf('Source URL', _sourceUrl),
              _tf('Notes', _notes, lines: 2),
              OutlinedButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.image_outlined, size: 18),
                label: Text(_imageName ?? (it?.imageUrl != null ? 'Replace image' : 'Add image (optional)'),
                    overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: _submit, child: Text(it == null ? 'Add' : 'Save')),
      ],
    );
  }
}

// ═════════════════════════ Categories sheet ═════════════════════════

class _CategoriesSheet extends StatefulWidget {
  final AppState app;
  const _CategoriesSheet({required this.app});

  @override
  State<_CategoriesSheet> createState() => _CategoriesSheetState();
}

class _CategoriesSheetState extends State<_CategoriesSheet> {
  AppState get app => widget.app;
  final _newName = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _newName.dispose();
    super.dispose();
  }

  void _snack(String msg, {bool error = false}) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: error ? Colors.red : Colors.green),
    );
  }

  Future<void> _run(Future<String?> Function() op, String ok) async {
    setState(() => _busy = true);
    final err = await op();
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(err ?? ok, error: err != null);
  }

  Future<void> _rename(RateMasterCategory c) async {
    final ctl = TextEditingController(text: c.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename category'),
        content: TextField(controller: ctl, decoration: const InputDecoration(labelText: 'Category name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, ctl.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    ctl.dispose();
    if (name == null || name.isEmpty || !mounted) return;
    await _run(() => app.renameRmCategory(c.id, name), 'Category renamed');
  }

  Future<void> _deleteForever(RateMasterCategory c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete permanently?'),
        content: Text('"${c.name}" will be gone for good. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete forever')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _run(() => app.deleteRmCategory(c.id), 'Category permanently deleted');
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: AnimatedBuilder(
        animation: app,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Rate categories',
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.navy)),
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
              if (_busy) const LinearProgressIndicator(),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newName,
                      decoration: const InputDecoration(labelText: 'New category name', isDense: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () async {
                      final name = _newName.text.trim();
                      if (name.isEmpty) return;
                      await _run(() => app.createRmCategory(name), 'Category added');
                      _newName.clear();
                    },
                    style: FilledButton.styleFrom(backgroundColor: AppColors.teal),
                    child: const Text('Add'),
                  ),
                ],
              ),
              if (app.rmCategories.isEmpty) ...[
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _busy ? null : () => _run(() => app.initRmCategories(), 'Default categories initialized'),
                  child: const Text('Initialize default categories'),
                ),
              ],
              const SizedBox(height: 12),
              for (final c in app.rmCategories)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: c.refNo == null ? null : Text(c.refNo!),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          tooltip: 'Rename',
                          onPressed: _busy ? null : () => _rename(c)),
                      IconButton(
                          icon: const Icon(Icons.archive_outlined, size: 18, color: Colors.red),
                          tooltip: 'Deactivate',
                          onPressed: _busy ? null : () => _run(() => app.deactivateRmCategory(c.id), 'Category deactivated')),
                    ],
                  ),
                ),
              if (app.rmInactiveCategories.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text('Inactive',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.inkMuted)),
                for (final c in app.rmInactiveCategories)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(c.name, style: const TextStyle(color: AppColors.inkMuted)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                            onPressed: _busy ? null : () => _run(() => app.recoverRmCategory(c.id), 'Category recovered'),
                            child: const Text('Recover')),
                        IconButton(
                            icon: const Icon(Icons.delete_forever_outlined, size: 18, color: Colors.red),
                            tooltip: 'Delete forever',
                            onPressed: _busy ? null : () => _deleteForever(c)),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}