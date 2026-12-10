import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/machinery_model.dart';
import 'compliance_ui.dart'; // CmBadge, CmTone, CmColors, CmEmpty (same helpers the other screens use)

const _budgets = <List<String>>[
  ['', 'Any'],
  ['1', 'Under ₹1 lakh'],
  ['2', '₹1–10 lakh'],
  ['3', '₹10–50 lakh'],
  ['4', 'Over ₹50 lakh'],
];

const _sorts = <List<String>>[
  ['stage', 'By work stage'],
  ['buy', 'Purchase price: low → high'],
  ['buyd', 'Purchase price: high → low'],
  ['rent', 'Rental (per day): low → high'],
  ['name', 'Name A → Z'],
];

class MachineryScreen extends StatefulWidget {
  const MachineryScreen({super.key});

  @override
  State<MachineryScreen> createState() => _MachineryScreenState();
}

class _MachineryScreenState extends State<MachineryScreen> {
  MachineryCatalog? _catalog;
  String? _error;

  String _section = 'all'; // all | L | H
  String _stage = '';
  String _budget = '';
  String _query = '';
  String _sort = 'stage';
  bool _onlyRent = false;
  bool _onlySrc = false;

  final Set<String> _open = {};
  Map<String, String> _myQuotes = {};

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final catalog = await MachineryCatalog.load();
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('mdb-my');
      if (saved != null) {
        _myQuotes = (jsonDecode(saved) as Map).map((k, v) => MapEntry(k.toString(), v.toString()));
      }
      if (mounted) setState(() => _catalog = catalog);
    } catch (e) {
      debugPrint('machinery load error: $e');
      if (mounted) setState(() => _error = 'Could not load the machinery database.');
    }
  }

  Future<void> _saveQuote(String id, String value) async {
    _myQuotes[id] = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('mdb-my', jsonEncode(_myQuotes));
  }

  Future<void> _launch(String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open the link.')));
    }
  }

  String _imgUrl(Machine m) =>
      'https://www.google.com/search?tbm=isch&q=${Uri.encodeComponent('${m.cleanName} construction machine on site')}';
  String _vidUrl(Machine m) =>
      'https://www.youtube.com/results?search_query=${Uri.encodeComponent('${m.cleanName} working on construction site India')}';
  String _brandUrl(Machine m) {
    final firstBrand = m.brands.split(',').first.trim();
    return 'https://www.google.com/search?q=${Uri.encodeComponent('$firstBrand ${m.cleanName} India price specifications')}';
  }

  List<Machine> _filtered() {
    final c = _catalog!;
    final q = _query.trim().toLowerCase();
    final r = c.machines.where((m) {
      if (_section != 'all' && m.section != _section) return false;
      if (_stage.isNotEmpty && m.stage != _stage) return false;
      if (!m.inBudget(_budget)) return false;
      if (_onlyRent && !m.availableOnRent) return false;
      if (_onlySrc && m.confidence == 'G') return false;
      if (q.isNotEmpty) {
        final hay = [m.name, m.replaces, m.brands, m.capabilities, m.stage, m.outputTitle].join(' ').toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    const big = 1e12;
    int cmp(Machine a, Machine b) {
      switch (_sort) {
        case 'buy':
          return (a.buyMin == 0 ? big : a.buyMin).compareTo(b.buyMin == 0 ? big : b.buyMin);
        case 'buyd':
          return (b.buyMax == 0 ? -1 : b.buyMax).compareTo(a.buyMax == 0 ? -1 : a.buyMax);
        case 'rent':
          return (a.rentPerDay == 0 ? big : a.rentPerDay).compareTo(b.rentPerDay == 0 ? big : b.rentPerDay);
        case 'name':
          return a.name.compareTo(b.name);
        default:
          final s = c.stages.indexOf(a.stage).compareTo(c.stages.indexOf(b.stage));
          return s != 0 ? s : a.section.compareTo(b.section);
      }
    }

    r.sort(cmp);
    return r;
  }

  CmTone _tone(String conf) => switch (conf) {
    'S' => CmTone.ok,
    'L' => CmTone.info,
    _ => CmTone.warn,
  };

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return Center(child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)));
    }
    if (_catalog == null) return const Center(child: CircularProgressIndicator());

    final c = _catalog!;
    final results = _filtered();
    final nL = c.machines.where((m) => m.section == 'L').length;
    final nH = c.machines.length - nL;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Construction Machinery Database',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: CmColors.text)),
        const SizedBox(height: 4),
        const Text(
          'Machines that replace manual labour, and the heavy machinery a project needs: what each does, '
              'brands sold in India, indicative purchase prices and rental rates.',
          style: TextStyle(fontSize: 12, color: CmColors.muted, height: 1.4),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            border: Border.all(color: CmColors.border),
            borderRadius: BorderRadius.circular(5),
          ),
          child: const Text(
            'Prices are indicative, mostly before GST. SOURCED = taken from a cited 2026 source · '
                'LIKELY = deduced from sources or known market ranges · GUESS = reasoned estimate, no source.',
            style: TextStyle(fontSize: 11, color: CmColors.muted, height: 1.4),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          ChoiceChip(
              label: Text('All (${c.machines.length})'),
              selected: _section == 'all',
              onSelected: (_) => setState(() => _section = 'all')),
          ChoiceChip(
              label: Text('Labour-saving ($nL)'),
              selected: _section == 'L',
              onSelected: (_) => setState(() => _section = 'L')),
          ChoiceChip(
              label: Text('Heavy ($nH)'),
              selected: _section == 'H',
              onSelected: (_) => setState(() => _section = 'H')),
        ]),
        const SizedBox(height: 10),
        TextField(
          decoration: const InputDecoration(
              labelText: 'Search machine, brand or work', prefixIcon: Icon(Icons.search)),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _sort,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Sort'),
          items: _sorts.map((s) => DropdownMenuItem(value: s[0], child: Text(s[1]))).toList(),
          onChanged: (v) => setState(() => _sort = v ?? 'stage'),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _stage,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Work stage'),
          items: [
            const DropdownMenuItem(value: '', child: Text('All stages')),
            ...c.stages.map((s) => DropdownMenuItem(value: s, child: Text(s))),
          ],
          onChanged: (v) => setState(() => _stage = v ?? ''),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _budget,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Budget (purchase)'),
          items: _budgets.map((b) => DropdownMenuItem(value: b[0], child: Text(b[1]))).toList(),
          onChanged: (v) => setState(() => _budget = v ?? ''),
        ),
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text('Only machines available on rent', style: TextStyle(fontSize: 13)),
          value: _onlyRent,
          onChanged: (v) => setState(() => _onlyRent = v ?? false),
        ),
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text('Only sourced / likely figures', style: TextStyle(fontSize: 13)),
          value: _onlySrc,
          onChanged: (v) => setState(() => _onlySrc = v ?? false),
        ),
        Text('Showing ${results.length} of ${c.machines.length}',
            style: const TextStyle(fontSize: 12, color: CmColors.muted)),
        const SizedBox(height: 10),
        if (results.isEmpty)
          const CmEmpty(title: 'No machine matches these filters', subtitle: 'Clear a filter or change the search.')
        else
          ...results.map(_card),
        const SizedBox(height: 16),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Sources', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          children: c.sources
              .map((s) => ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Text(s.key, style: const TextStyle(fontSize: 11, color: CmColors.muted)),
            title: Text(s.title, style: const TextStyle(fontSize: 12)),
            trailing: const Icon(Icons.open_in_new, size: 16),
            onTap: () => _launch(s.url),
          ))
              .toList(),
        ),
      ],
    );
  }

  Widget _kv(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label.toUpperCase(),
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: CmColors.muted)),
      const SizedBox(height: 2),
      Text(value, style: const TextStyle(fontSize: 12.5, color: CmColors.text, height: 1.35)),
    ]),
  );

  Widget _card(Machine m) {
    final open = _open.contains(m.id);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        border: Border.all(color: CmColors.border),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        InkWell(
          onTap: () => setState(() => open ? _open.remove(m.id) : _open.add(m.id)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                CmBadge(m.isLabour ? 'LABOUR-SAVING' : 'HEAVY', tone: CmTone.neutral),
                const SizedBox(width: 8),
                CmBadge(m.confidenceLabel, tone: _tone(m.confidence)),
                const Spacer(),
                Icon(open ? Icons.expand_less : Icons.expand_more, size: 20),
              ]),
              const SizedBox(height: 8),
              Text(m.name,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: CmColors.text)),
              const SizedBox(height: 3),
              Text('${m.stage} · replaces: ${m.replaces}',
                  style: const TextStyle(fontSize: 11, color: CmColors.muted, height: 1.35)),
              const SizedBox(height: 8),
              if (m.outputTitle.isNotEmpty) _kv('Output / capacity', m.outputTitle),
              _kv('Buy', m.buyText),
              _kv('Rent', m.rentText),
            ]),
          ),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Divider(height: 1),
              const SizedBox(height: 10),
              if (m.outputDetail.isNotEmpty) _kv('How the output is worked out', m.outputDetail),
              _kv('What it does', m.capabilities),
              _kv('Brands in India', m.brands),
              if (m.labourSaved.isNotEmpty) _kv('Labour saved', m.labourSaved),
              if (m.notes.isNotEmpty) _kv('Notes', m.notes),
              if (m.sources.isNotEmpty) _kv('Sources', m.sources.join(', ')),
              Wrap(spacing: 8, runSpacing: 4, children: [
                OutlinedButton.icon(
                    onPressed: () => _launch(_imgUrl(m)),
                    icon: const Icon(Icons.image_outlined, size: 16),
                    label: const Text('Photos')),
                OutlinedButton.icon(
                    onPressed: () => _launch(_vidUrl(m)),
                    icon: const Icon(Icons.play_arrow, size: 16),
                    label: const Text('Video')),
                OutlinedButton.icon(
                    onPressed: () => _launch(_brandUrl(m)),
                    icon: const Icon(Icons.search, size: 16),
                    label: const Text('Brand & price')),
              ]),
              const SizedBox(height: 10),
              TextFormField(
                initialValue: _myQuotes[m.id] ?? '',
                decoration: const InputDecoration(
                  labelText: 'My quote / supplier (saved on this device)',
                  hintText: 'e.g. ₹1,450/hr wet — Karthik Earthmovers, 12 Nov',
                ),
                onChanged: (v) => _saveQuote(m.id, v),
              ),
            ]),
          ),
      ]),
    );
  }
}