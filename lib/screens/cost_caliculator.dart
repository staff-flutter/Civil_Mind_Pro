import 'package:flutter/material.dart';
import '../app_state.dart'; // adjust paths to match your folders
import '../widgets/project_record.dart';
import '../boq/boq_models.dart';
import '../boq/boq_state.dart';
import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import '../boq/boq_export.dart';

/// CivilMind Pro — Cost Calculator content (all 6 steps).
///
/// This widget has NO Scaffold, sidebar, or drawer of its own — it's meant
/// to be dropped into the content area of a shell you already have.
/// It renders the top bar (project selector + "New Calculation"), the step
/// progress bar, the current step's body, and (on step 1) the footer
/// "Next" bar.

// ───────────────────────── Theme tokens ─────────────────────────
class CmColors {
  static const navy = Color(0xFF12305F);
  static const navyDeep = Color(0xFF0C2247);
  static const blue = Color(0xFF1F4FA3);
  static const teal = Color(0xFF1A8A9A);
  static const tealDark = Color(0xFF146F7D);
  static const tealTint = Color(0xFFDCF0F4);
  static const tealBorder = Color(0xFF6FB9C6);
  static const bg = Color(0xFFF1F4F8);
  static const surface = Colors.white;
  static const border = Color(0xFFDBE2EA);
  static const text = Color(0xFF17233A);
  static const muted = Color(0xFF6B7A90);
  static const faint = Color(0xFF9AA7B8);
  static const infoBg = Color(0xFFE3F3EF);
  static const infoText = Color(0xFF1D6B5C);
  static const infoBar = Color(0xFF35B39A);
  static const warnBg = Color(0xFFFCEAF0);
  static const warnBorder = Color(0xFFF0B8CC);
  static const warnText = Color(0xFF9A2F52);
  static const sidebarText = Color(0xFFC9D6EE);
  static const sidebarMuted = Color(0xFF8EA6D3);
  static const green = Color(0xFF1FB58A);
}

// ───────────────────────── Category data ─────────────────────────
class WorkCategory {
  const WorkCategory(this.id, this.phase, this.name, this.standard);
  final String id; // F01…F19
  final String phase; // P1 / P2 / P3
  final String name;
  final String standard;
}

const List<WorkCategory> kCategories = [
  WorkCategory('F01', 'P1', 'Brickwork', 'IS 2212:1991'),
  WorkCategory('F02', 'P1', 'Concrete Mix', 'IS 456:2000'),
  WorkCategory('F03', 'P1', 'Plastering', 'IS 1661:1972'),
  WorkCategory('F04', 'P1', 'Steel / RCC', 'IS 456:2000'),
  WorkCategory('F05', 'P1', 'Foundation & PCC', 'IS 1080:1985'),
  WorkCategory('F06', 'P1', 'Flooring & Tiling', 'IS 1237:1980'),
  WorkCategory('F07', 'P2', 'Waterproofing', 'IS 2645:2003'),
  WorkCategory('F08', 'P2', 'Paint & Putty', 'NBC 2016'),
  WorkCategory('F09', 'P2', 'RCC Slab', 'IS 456 CL.24'),
  WorkCategory('F10', 'P2', 'RCC Column', 'IS 456 CL.39'),
  WorkCategory('F11', 'P2', 'RCC Beam BBS', 'IS 456 CL.26'),
  WorkCategory('F12', 'P2', 'Staircase', 'IS 456 CL.33'),
  WorkCategory('F13', 'P3', 'Drainage & Plumbing', 'IS 1742:1983'),
  WorkCategory('F14', 'P3', 'Septic & Water Tank', 'IS 2470:1985'),
  WorkCategory('F15', 'P2', 'Earthwork', 'IS 3720'),
  WorkCategory('F16', 'P3', 'Electrical Load', 'IS 732:1989'),
  WorkCategory('F17', 'P1', 'AAC / Hollow Brick', 'IS 2185 Pt.3'),
  WorkCategory('F18', 'P1', 'Thumb Rules', 'BH Data/NBC'),
  WorkCategory('F19', 'P3', 'Compound Wall', 'IRC SP:72'),
  WorkCategory('RC20', 'P2', 'False Ceiling', 'Rate Card 2026'),
  WorkCategory('RC21', 'P2', 'Gypsum Partition', 'Rate Card 2026'),
  WorkCategory('RC22', 'P2', 'Fabrication', 'Rate Card 2026'),
  WorkCategory('RC23', 'P2', 'Roofing', 'Rate Card 2026'),
  WorkCategory('RC24', 'P3', 'Misc. Interior Civil Works', 'Rate Card 2026'),
];

final Map<String, WorkCategory> kCategoryById = {
  for (final c in kCategories) c.id: c,
};

const List<String> kSteps = [
  'Select Categories',
  'Enter Dimensions',
  'Formula Engine',
  'Cost & BOQ Viewer',
  'Approve',
  'Export',
];


// ───────────────────────── Formula / rate-card model ─────────────────────────

typedef _V = Map<String, String>;

const double kCftToCum = 0.0283168;
const double kCumToCft = 35.3147;
const double kSqftToSqm = 0.092903;
const double kBagCum = 0.0347; // one 50 kg cement bag, loose volume
const double kBagCft = 1.2254;
const double kLorryCum = 5; // loose soil per tipper lorry
const double kSteelDensity = 7850; // kg/cum
const double kConcreteDryFactor = 1.54; // wet → dry volume (IS 456 practice)
const double kLabourMasonRate = 900;
const double kLabourHelperRate = 600;

/// Single source of truth for rates (Chennai, May 2026 — same as HTML RATES).
class Rate {
  static const cement = 390.0,
      sandRiver = 35.0,
      sandM = 30.0,
      agg20 = 34.0,
      brick = 9.0,
      aac = 50.0,
      steelKg = 60.0,
      steelMT = 60000.0,
      bindingWire = 80.0,
      tileVitrifiedSqft = 55.0,
      tileCeramicSqft = 30.0,
      puttyKg = 28.0,
      primerL = 120.0,
      paintIntL = 210.0,
      liquidWp = 180.0,
      pvcPipeM100 = 280.0,
      labourPlasterSqft = 20.0,
      labourTileSqft = 45.0,
      labourPaintSqft = 12.0,
      labourPlumbingM = 45.0,
      concreteLabourCum = 4500.0;
  static const cablePerM = {6: 110.0, 10: 185.0, 16: 290.0};
}

// ── small parsing helpers ──
double _n(_V v, String key) => double.tryParse(v[key] ?? '') ?? 0;

/// JS num(x, d): empty/invalid → default d, a typed 0 stays 0.
double _num(_V v, String key, double d) {
  final raw = (v[key] ?? '').trim();
  if (raw.isEmpty) return d;
  return double.tryParse(raw) ?? d;
}

String _s(_V v, String key) => v[key] ?? '';
double _r2(double x) => (x * 100).round() / 100;
double _sum(List<double> m) => m.fold(0.0, (a, b) => a + b);
double _pos(double x) => x < 0 ? 0 : x;

double _numIn(String s, double d) {
  final m = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(s);
  return m != null ? double.parse(m.group(1)!) : d;
}

double _ratioOf(String s, double d) {
  final m = RegExp(r'1:(\d+(?:\.\d+)?)').firstMatch(s);
  return m != null ? double.parse(m.group(1)!) : d;
}

String _fmtN(double x) => x == x.roundToDouble() ? x.toInt().toString() : x.toString();

// ── concrete mixes (nominal, by volume: cement : sand : aggregate) ──
const Map<String, List<double>> kMix = {
  'M10': [1, 3, 6],
  'M15': [1, 2, 4],
  'M20': [1, 1.5, 3],
  'M25': [1, 1, 2],
  'M30': [1, 1, 2], // design mix — lab testing required
};
List<double> _mix(String grade) =>
    kMix[RegExp(r'M\d+').firstMatch(grade)?.group(0) ?? 'M20'] ?? kMix['M20']!;
const List<double> _m20 = [1, 1.5, 3];

// ── brickwork helpers ──
double _brickT(_V v) => _s(v, 'thickness').contains('4.5') ? 0.375 : 0.75;
double _mortarRatio(_V v) => _ratioOf(_s(v, 'mortar'), 6);
double _brickVolCum(_V v) => _n(v, 'length') * _n(v, 'height') * _brickT(v) * kCftToCum;
double _dryMortarCum(_V v) => _brickVolCum(v) * 0.3;
double _cwVol(_V v) => _r2(_num(v, 'length', 0) * _num(v, 'height', 5) * 0.75 * kCftToCum);
double _factorFromLabel(String label) => _numIn(label, 0);

// ───────────────────────── model classes ─────────────────────────
class DimensionField {
  const DimensionField(this.key, this.label,
      {this.hint = '', this.options, this.wide = false});
  final String key;
  final String label;
  final String hint;
  final List<String>? options;
  final bool wide; // true = field takes a full row (used for long dropdowns)
  bool get isDropdown => options != null;
}


class MaterialLine {
  const MaterialLine({
    required this.description,
    required this.isCode,
    required this.unit,
    required this.qty,
    this.rate = 0,
    this.rateBuilder,
    this.descriptionBuilder,
    this.unitBuilder,
    this.when,
    this.exact = false,
  });
  final String description;
  final String Function(_V v)? descriptionBuilder;
  final String isCode;
  final String unit;
  final String Function(_V v)? unitBuilder; // unit that depends on the input
  final double Function(_V v) qty;
  final double rate;
  final double Function(_V v)? rateBuilder;
  final bool Function(_V v)? when;
  final bool exact; // true = keep the typed quantity, no round-up

  String descriptionFor(_V v) => descriptionBuilder?.call(v) ?? description;
  String unitFor(_V v) => unitBuilder?.call(v) ?? unit;
  double rateFor(_V v) => rateBuilder?.call(v) ?? rate;
  bool applies(_V v) => when?.call(v) ?? true;
}
class LabourLine {
  const LabourLine({
    required this.description,
    required this.unit,
    required this.qty,
    required this.rate,
    this.when,
  });
  final String description;
  final String unit;
  final double Function(_V v) qty;
  final double rate;
  final bool Function(_V v)? when;
  bool applies(_V v) => when?.call(v) ?? true;
}

class CategoryConfig {
  const CategoryConfig({
    required this.fields,
    this.materials = const [],
    this.labour = const [],
    this.warnings,
  });
  final List<DimensionField> fields;
  final List<MaterialLine> materials;
  final List<LabourLine> labour;
  final List<String> Function(_V v)? warnings;
}

/// Cement / sand / aggregate lines for any concrete or PCC volume.
/// dry volume = wet × 1.54 × (1 + wastage); each material = its share of the mix.
List<MaterialLine> _concreteLines({
  required double Function(_V) wetCum,
  required List<double> Function(_V) mix,
  double Function(_V)? waste,
  String Function(_V)? cementDesc,
  String tag = '',
  String isCode = 'IS 456:2000',
}) {
  double dry(_V v) => wetCum(v) * kConcreteDryFactor * (1 + (waste?.call(v) ?? 0) / 100);
  return [
    MaterialLine(
      description: 'Cement$tag',
      descriptionBuilder: cementDesc,
      isCode: isCode,
      unit: 'bags',
      rate: Rate.cement,
      qty: (v) {
        final m = mix(v);
        return dry(v) * (m[0] / _sum(m)) / kBagCum;
      },
    ),
    MaterialLine(
      description: 'M-Sand (fine aggregate)$tag',
      isCode: 'IS 383:2016',
      unit: 'cft',
      rate: Rate.sandM,
      qty: (v) {
        final m = mix(v);
        return dry(v) * (m[1] / _sum(m)) * 35.31;
      },
    ),
    MaterialLine(
      description: '20mm coarse aggregate$tag',
      isCode: 'IS 383:2016',
      unit: 'cft',
      rate: Rate.agg20,
      qty: (v) {
        final m = mix(v);
        return dry(v) * (m[2] / _sum(m)) * 35.31;
      },
    ),
  ];
}

// ───────────────────────── Category data ─────────────────────────
// Flooring helpers (F06)
bool _isTile(_V v) => _s(v, 'workType').startsWith('Tiling');
double _floorThkMm(_V v) => _isTile(v) ? 25 : (_s(v, 'workType').contains('40 mm') ? 40 : 25);
double _floorArea(_V v) => _n(v, 'floorArea');
double _floorWaste(_V v) => _num(v, 'wastage', 10);
double _floorDryCft(_V v) =>
    _floorArea(v) * (_floorThkMm(v) / 304.8) * 1.33 * (1 + _floorWaste(v) / 100);
double _floorRatio(_V v) => _ratioOf(_s(v, 'mortar'), 4);
double _tileSqm(_V v) {
  final a = _numIn(_s(v, 'tileSize'), 600) / 1000;
  return a * a;
}

double _crewDays(_V v) => _floorArea(v) / (_floorThkMm(v) == 40 ? 300 : 350);

// Paint helpers (F08)
double _netPaint(_V v) =>
    _pos(_n(v, 'wallArea') - _n(v, 'doors') * 21 - _n(v, 'windows') * 12);

// RCC volumes
double _slabVol(_V v) =>
    _n(v, 'length') * _n(v, 'width') * kSqftToSqm * (_num(v, 'depth', 5) * 25.4 / 1000);
double _colVol(_V v) {
  final s = _numIn(_s(v, 'size'), 230) / 1000;
  return s * s * _num(v, 'height', 10) * 0.3048 * _num(v, 'noOfColumns', 1);
}

double _beamVol(_V v) =>
    _num(v, 'noOfBeams', 1) *
        _num(v, 'length', 10) *
        0.3048 *
        (_num(v, 'width', 230) / 1000) *
        (_num(v, 'depth', 350) / 1000);

// Staircase geometry (metres)
double _stRisers(_V v) {
  final r = _num(v, 'riser', 175);
  return r <= 0 ? 0 : (_num(v, 'floorHeight', 3000) / r).roundToDouble();
}

double _stActRiserMm(_V v) {
  final n = _stRisers(v);
  return n == 0 ? 0 : _num(v, 'floorHeight', 3000) / n;
}

const double _waist = 0.15; // waist-slab thickness assumed (m)

double _stVolPerRiser(_V v) {
  final r = _stActRiserMm(v) / 1000, t = _num(v, 'tread', 250) / 1000;
  final w = _num(v, 'width', 3.5) * 0.3048;
  final slant = math.sqrt(r * r + t * t);
  return w * (0.5 * t * r + _waist * slant);
}

double _stVol(_V v) => _stRisers(v) * _num(v, 'floors', 1) * _stVolPerRiser(v);

double _stFormSqft(_V v) {
  final r = _stActRiserMm(v) / 1000, t = _num(v, 'tread', 250) / 1000;
  final w = _num(v, 'width', 3.5) * 0.3048;
  final slant = math.sqrt(r * r + t * t);
  final perRiser = w * (slant + r) + 2 * (0.5 * t * r + _waist * slant);
  return perRiser * _stRisers(v) * _num(v, 'floors', 1) / kSqftToSqm;
}

// Electrical helpers (F16)
double _totalW(_V v) =>
    _n(v, 'lights') * 18 + _n(v, 'fans') * 75 + _n(v, 'ac') * 1500 + _n(v, 'geysers') * 2000;
double _demandW(_V v) => (_totalW(v) * 0.65).roundToDouble();
double _currentA(_V v) => (_demandW(v) / 230 * 1.1).roundToDouble();
double _mcbA(_V v) {
  const std = [6, 10, 16, 20, 25, 32, 40, 63, 100];
  return std.firstWhere((r) => r >= _currentA(v), orElse: () => 100).toDouble();
}

int _cableSqmm(_V v) => _currentA(v) <= 25 ? 6 : (_currentA(v) <= 40 ? 10 : 16);

// Drainage helpers (F13)
double _dia(_V v) => _numIn(_s(v, 'dia'), 100);
double _pipeRate(_V v) => Rate.pvcPipeM100 * (_dia(v) / 100);
double _gradient(_V v) => const {75: 60.0, 100: 60.0, 150: 100.0}[_dia(v).round()] ?? 60;
// Septic helpers (F14)
double _persons(_V v) => _num(v, 'persons', 5);
double _septicL(_V v) => math.max(2000, _persons(v) * 210);
double _ohtL(_V v) => (_persons(v) * _num(v, 'lpcd', 135) / 3 / 100).ceilToDouble() * 100;
double _sumpL(_V v) => (_persons(v) * _num(v, 'lpcd', 135) * 2 / 3 / 100).ceilToDouble() * 100;

// Foundation helpers (F05)
double _soilSwell(_V v) {
  final s = _s(v, 'soilType');
  return s.contains('Black') ? 1.20 : (s.contains('Clay') ? 1.15 : 1.10);
}

double _excavCum(_V v) =>
    _n(v, 'footingLength') * _n(v, 'footingWidth') * _n(v, 'excavationDepth') * kCftToCum;
// 75 mm PCC bed (0.075 m) over footing plan area
double _pccCum(_V v) => _n(v, 'footingLength') * _n(v, 'footingWidth') * kSqftToSqm * 0.075;

// AAC helpers (F17)
bool _aac100(_V v) => _s(v, 'blockSize').contains('600x100');
class RateService {
  const RateService(this.id, this.name, this.unit, this.rate);
  final int id;
  final String name;
  final String unit;
  final double rate;
  String get label => '$name · $unit · ₹${_formatIndian(rate.round())}';
}

const List<RateService> kRcFalseCeiling = [
  RateService(109, 'Gypsum false ceiling – plain, GI framework + 12.5 mm board', 'sqft', 120),
  RateService(110, 'Gypsum false ceiling – stepped / cove design', 'sqft', 165),
  RateService(111, 'Mineral fibre grid ceiling – 600x600 mm', 'sqft', 155),
  RateService(112, 'Calcium silicate board ceiling – wet/high-humidity area', 'sqft', 185),
  RateService(113, 'Gypsum ceiling access panel – 450x450 / 600x600', 'nos', 1100),
  RateService(114, 'Ceiling cove / pelmet formation – gypsum', 'rft', 280),
];

const List<RateService> kRcGypsumPartition = [
  RateService(115, 'Gypsum partition – single layer each side, 50/70 mm stud', 'sqft', 145),
  RateService(116, 'Gypsum partition – double layer each side', 'sqft', 220),
  RateService(117, 'Gypsum partition with rockwool acoustic insulation', 'sqft', 205),
  RateService(118, 'Moisture-resistant gypsum partition – wet-area grade', 'sqft', 190),
  RateService(119, 'Cement board partition – wet/external protected area', 'sqft', 240),
];

const List<RateService> kRcFabrication = [
  RateService(120, 'MS fabrication – general frames / supports, supply & fabrication', 'kg', 145),
  RateService(121, 'MS grill – simple design, fabricated & installed', 'sqft', 320),
  RateService(122, 'MS staircase / balcony railing – simple vertical design', 'rft', 1250),
  RateService(123, 'SS 304 handrail – 50 mm top rail with supports', 'rft', 1650),
  RateService(124, 'MS loft / utility storage frame – basic structure', 'sqft', 450),
];

const List<RateService> kRcRoofing = [
  RateService(56, 'Weathering course / terrace screed – 50 mm avg.', 'sqft', 145),
  RateService(57, 'Terrace tile laying – tile excluded', 'sqft', 85),
  RateService(125, 'GI/PPGI roofing sheet – sheet fixing on existing frame', 'sqft', 125),
  RateService(126, 'PPGL roofing sheet – premium coated, on existing frame', 'sqft', 155),
  RateService(127, 'Polycarbonate roofing – solid/multiwall sheet on existing frame', 'sqft', 175),
  RateService(128, 'Roof insulation under metal sheet – foil/bubble/PEF standard', 'sqft', 75),
];

const List<RateService> kRcMisc = [
  RateService(58, 'Door/window opening in 4.5 in brick wall', 'sqft opening', 180),
  RateService(59, 'Door/window opening in 9 in brick wall', 'sqft opening', 260),
  RateService(60, 'RCC lintel – small openings', 'rft', 650),
  RateService(66, 'Honeycomb / RCC patch repair', 'sqft', 250),
  RateService(67, 'Wall chase closing after MEP', 'rft', 95),
  RateService(129, 'Debris removal & disposal – mini load / small renovation', 'load', 5500),
  RateService(130, 'Floor / lift / common-area protection during renovation', 'sqft', 28),
  RateService(131, 'Scaffolding – mobile/standard internal height up to 15 ft', 'day', 1800),
  RateService(132, 'Final construction cleaning – post civil/interior work', 'sqft', 12),
];

/// One service dropdown + one quantity box; cost = quantity × service rate.
CategoryConfig _rateCardConfig(String title, List<RateService> list) {
  RateService svc(_V v) =>
      list.firstWhere((s) => s.label == _s(v, 'service'), orElse: () => list.first);
  return CategoryConfig(
    fields: [
      DimensionField('service', 'Rate Card Service / Work Item',
          options: [for (final s in list) s.label], wide: true),
      const DimensionField('quantity', 'Service Quantity',
          hint: 'Enter quantity as per the selected unit'),
    ],
    materials: [
      MaterialLine(
        description: title,
        descriptionBuilder: (v) => svc(v).name,
        isCode: 'VL Rate Card 2026',
        unit: 'unit',
        unitBuilder: (v) => svc(v).unit,
        rateBuilder: (v) => svc(v).rate,
        exact: true,
        qty: (v) => _n(v, 'quantity'),
      ),
    ],
    warnings: (v) => _n(v, 'quantity') <= 0
        ? ['$title: enter the service quantity before running the Formula Engine']
        : [
      '$title: priced at the Vertical Living Rate Card service rate. '
          'A detailed material / labour recipe is not configured for this trade.'
    ],
  );
}

final Map<String, CategoryConfig> kCategoryConfigs = {
  // ───────────── F01 Brickwork ─────────────
  'F01': CategoryConfig(
    fields: const [
      DimensionField('length', 'Wall Length (ft)', hint: 'e.g. 40'),
      DimensionField('height', 'Wall Height (ft)', hint: 'e.g. 10'),
      DimensionField('thickness', 'Wall Thickness',
          options: ['9 inch (main wall)', '4.5 inch (partition)']),
      DimensionField('mortar', 'Mortar Ratio',
          options: ['1:6 (standard)', '1:4 (exposed)', '1:3 (rich)']),
      DimensionField('wastage', 'Wastage %', hint: 'Typically 10-15%'),
    ],
    materials: [
      MaterialLine(
        description: 'Solid bricks',
        descriptionBuilder: (v) => 'Solid bricks (${_brickT(v) == 0.75 ? '9' : '4.5'}-inch wall)',
        isCode: 'IS 2212:1991 Cl.5',
        unit: 'nos',
        rate: Rate.brick,
        qty: (v) => _brickVolCum(v) * 500 * (1 + _num(v, 'wastage', 10) / 100),
      ),
      MaterialLine(
        description: 'Cement',
        descriptionBuilder: (v) => 'Cement (1:${_mortarRatio(v).toInt()} mortar)',
        isCode: 'IS 2212:1991',
        unit: 'bags',
        rate: Rate.cement,
        qty: (v) => _dryMortarCum(v) * (1 / (_mortarRatio(v) + 1)) / kBagCum,
      ),
      MaterialLine(
        description: 'River sand (mortar)',
        isCode: 'IS 2116:1980',
        unit: 'cft',
        rate: Rate.sandRiver,
        qty: (v) {
          final r = _mortarRatio(v);
          return _dryMortarCum(v) * (r / (r + 1)) * 35.31;
        },
      ),
    ],
    labour: [
      LabourLine(
        description: 'Brickwork labour',
        unit: 'cum',
        rate: kLabourMasonRate * 2,
        qty: (v) => _r2(_brickVolCum(v)),
      ),
    ],
    warnings: (v) => _n(v, 'length') * _n(v, 'height') > 500
        ? ['Brickwork: large wall area — verify structural requirements']
        : [],
  ),

  // ───────────── F02 Concrete Mix (grade-aware) ─────────────
  'F02': CategoryConfig(
    fields: const [
      DimensionField('length', 'Length (ft)', hint: 'e.g. 20'),
      DimensionField('width', 'Width (ft)', hint: 'e.g. 15'),
      DimensionField('depth', 'Depth (inches)', hint: 'e.g. 6'),
      DimensionField('grade', 'Concrete Grade',
          options: ['M10 (PCC)', 'M15', 'M20 (standard RCC)', 'M25', 'M30 (design mix)']),
      DimensionField('wastage', 'Wastage %', hint: '2'),
    ],
    materials: _concreteLines(
      wetCum: (v) => _n(v, 'length') * _n(v, 'width') * (_n(v, 'depth') / 12) * kCftToCum,
      mix: (v) => _mix(_s(v, 'grade')),
      waste: (v) => _num(v, 'wastage', 2),
      cementDesc: (v) {
        final g = RegExp(r'M\d+').firstMatch(_s(v, 'grade'))?.group(0) ?? 'M20';
        final m = _mix(g);
        return 'Cement ($g, ${_fmtN(m[0])}:${_fmtN(m[1])}:${_fmtN(m[2])})';
      },
    ),
    labour: [
      LabourLine(
        description: 'Concrete mixing & placing labour',
        unit: 'cum',
        rate: Rate.concreteLabourCum,
        qty: (v) => _r2(_n(v, 'length') * _n(v, 'width') * (_n(v, 'depth') / 12) * kCftToCum),
      ),
    ],
    warnings: (v) => _s(v, 'grade').startsWith('M30')
        ? ['M30 is a design mix — lab testing required before use']
        : [],
  ),

  // ───────────── F03 Plastering ─────────────
  'F03': CategoryConfig(
    fields: const [
      DimensionField('area', 'Area to Plaster (sqft)', hint: 'e.g. 2400 (both sides of walls)'),
      DimensionField('thickness', 'Plaster Thickness (mm)',
          options: ['12mm — Internal (1:4)', '15mm — External (1:6)', '6mm — Ceiling (1:3)']),
      DimensionField('mortar', 'Mortar Ratio', options: ['1:4', '1:6', '1:3']),
    ],
    materials: [
      MaterialLine(
        description: 'Cement',
        descriptionBuilder: (v) =>
        'Cement (1:${_fmtN(_ratioOf(_s(v, 'mortar'), 4))} mortar, ${_fmtN(_numIn(_s(v, 'thickness'), 12))}mm thick)',
        isCode: 'IS 1661:1972',
        unit: 'bags',
        rate: Rate.cement,
        qty: (v) {
          final dry = _n(v, 'area') * kSqftToSqm * (_numIn(_s(v, 'thickness'), 12) / 1000) * 1.35;
          return dry * (1 / (_ratioOf(_s(v, 'mortar'), 4) + 1)) / kBagCum;
        },
      ),
      MaterialLine(
        description: 'River sand',
        isCode: 'IS 1661:1972',
        unit: 'cft',
        rate: Rate.sandRiver,
        qty: (v) {
          final r = _ratioOf(_s(v, 'mortar'), 4);
          final dry = _n(v, 'area') * kSqftToSqm * (_numIn(_s(v, 'thickness'), 12) / 1000) * 1.35;
          return dry * (r / (r + 1)) * 35.31;
        },
      ),
    ],
    labour: [
      LabourLine(
        description: 'Plastering labour',
        unit: 'sqft',
        rate: Rate.labourPlasterSqft,
        qty: (v) => _n(v, 'area'),
      ),
    ],
  ),

  // ───────────── F04 Steel / RCC (thumb rule) ─────────────
  'F04': CategoryConfig(
    fields: const [
      DimensionField('builtUpArea', 'Built-Up Area (sqft)', hint: 'e.g. 2400'),
      DimensionField('buildingType', 'Building Type', options: [
        'Residential (4.5 kg/sqft)',
        'Commercial (5.0 kg/sqft)',
        'High-Rise (6.0 kg/sqft)',
      ]),
    ],
    materials: [
      MaterialLine(
        descriptionBuilder: (v) =>
        'TMT Fe500 steel bars (${_s(v, 'buildingType').split(' ').first.toLowerCase()} thumb rule)',
        description: 'TMT Fe500 steel bars',
        isCode: 'IS 456:2000 / IS 1786:2008',
        unit: 'MT',
        rate: Rate.steelMT,
        qty: (v) => _r2(_n(v, 'builtUpArea') * _factorFromLabel(_s(v, 'buildingType')) / 1000),
      ),
      MaterialLine(
        description: 'Steel binding wire (1% of steel)',
        isCode: 'IS 280:2006',
        unit: 'kg',
        rate: Rate.bindingWire,
        qty: (v) => _n(v, 'builtUpArea') * _factorFromLabel(_s(v, 'buildingType')) * 0.01,
      ),
    ],
    labour: [
      LabourLine(
        description: 'Bar bending & fixing labour',
        unit: 'MT',
        rate: 4500,
        qty: (v) => _r2(_n(v, 'builtUpArea') * _factorFromLabel(_s(v, 'buildingType')) / 1000),
      ),
    ],
    warnings: (v) => _n(v, 'builtUpArea') * _factorFromLabel(_s(v, 'buildingType')) / 1000 > 50
        ? ['Large steel quantity — get structural engineer BOQ for accuracy']
        : [],
  ),

  // ───────────── F05 Foundation & PCC ─────────────
  'F05': CategoryConfig(
    fields: const [
      DimensionField('footingLength', 'Footing Length (ft)', hint: 'e.g. 5'),
      DimensionField('footingWidth', 'Footing Width (ft)', hint: 'e.g. 4'),
      DimensionField('excavationDepth', 'Excavation Depth (ft)', hint: 'e.g. 5'),
      DimensionField('soilType', 'Soil Type',
          options: ['Sandy (swell 10%)', 'Clay (swell 15%)', 'Black Cotton (swell 20%)']),
    ],
    materials: [
      MaterialLine(
        description: 'Earth excavation',
        descriptionBuilder: (v) =>
        'Earth excavation (${_s(v, 'soilType').split(' (').first.toLowerCase()} soil)',
        isCode: 'IS 3764:1992',
        unit: 'cum',
        rate: 650,
        qty: (v) => _r2(_excavCum(v)), // paid on bank (in-situ) volume
      ),
      MaterialLine(
        description: 'Lorry disposal (loose soil)',
        isCode: '—',
        unit: 'nos',
        rate: 1800,
        qty: (v) => _excavCum(v) * _soilSwell(v) / kLorryCum, // loose volume ÷ lorry capacity
      ),
      MaterialLine(
        description: 'PCC M10 75mm bed — volume (materials priced below)',
        isCode: 'IS 456:2000',
        unit: 'cum',
        rate: 0,
        qty: (v) => _r2(_pccCum(v)),
      ),
      ..._concreteLines(
        wetCum: _pccCum,
        mix: (_) => kMix['M10']!,
        tag: ' for PCC (1:3:6)',
      ),
    ],
    labour: [
      LabourLine(
        description: 'PCC mixing & laying labour',
        unit: 'cum',
        rate: Rate.concreteLabourCum,
        qty: (v) => _r2(_pccCum(v)),
      ),
    ],
    warnings: (v) => _s(v, 'soilType').contains('Black')
        ? ['Black cotton soil: extra waterproofing and lime treatment recommended']
        : [],
  ),

  // ───────────── F06 Flooring, Screed & Tiling ─────────────
  'F06': CategoryConfig(
    fields: const [
      DimensionField('floorArea', 'Floor Area (sqft)', hint: 'e.g. 800'),
      DimensionField('workType', 'Work Type', options: [
        'Tiling (vitrified / ceramic)',
        'Cement mortar flooring – 25 mm',
        'Cement mortar flooring – 40 mm',
        'Floor screed – 25 mm',
        'Floor screed – 40 mm',
        'IPS / smooth cement finish (25 mm)',
      ]),
      DimensionField('mortar', 'Cement Mortar Ratio', options: ['1:4', '1:5', '1:6']),
      DimensionField('tileType', 'Tile Type (tiling only)',
          options: ['Vitrified (₹55/sqft)', 'Ceramic (₹30/sqft)']),
      DimensionField('tileSize', 'Tile Size (tiling only)',
          options: ['600x600mm', '400x400mm', '300x300mm']),
      DimensionField('wastage', 'Wastage %', hint: '10'),
    ],
    materials: [
      MaterialLine(
        description: 'Tiles',
        descriptionBuilder: (v) =>
        '${_s(v, 'tileType').startsWith('Vit') ? 'Vitrified' : 'Ceramic'} tiles (${_s(v, 'tileSize')})',
        isCode: 'IS 1237:1980',
        unit: 'nos',
        when: _isTile,
        // rate per tile = ₹/sqft × sqft per tile
        rateBuilder: (v) =>
        (_s(v, 'tileType').startsWith('Vit') ? Rate.tileVitrifiedSqft : Rate.tileCeramicSqft) *
            (_tileSqm(v) / kSqftToSqm),
        qty: (v) => _floorArea(v) * kSqftToSqm / _tileSqm(v) * (1 + _floorWaste(v) / 100),
      ),
      MaterialLine(
        description: 'Cement',
        descriptionBuilder: (v) => _isTile(v)
            ? 'Cement (bedding mortar 1:${_fmtN(_floorRatio(v))}, 25 mm)'
            : 'Cement for ${_s(v, 'workType')} (CM 1:${_fmtN(_floorRatio(v))})',
        isCode: 'IS 1237:1980',
        unit: 'bags',
        rate: Rate.cement,
        qty: (v) => _floorDryCft(v) / (_floorRatio(v) + 1) / kBagCft,
      ),
      MaterialLine(
        description: 'M-Sand',
        descriptionBuilder: (v) =>
        _isTile(v) ? 'M-Sand (bedding)' : 'M-Sand for ${_s(v, 'workType')}',
        isCode: 'IS 1237:1980',
        unit: 'cft',
        rate: Rate.sandM,
        qty: (v) => _floorDryCft(v) * (_floorRatio(v) / (_floorRatio(v) + 1)),
      ),
    ],
    labour: [
      LabourLine(
        description: 'Tiling labour',
        unit: 'sqft',
        rate: Rate.labourTileSqft,
        when: _isTile,
        qty: _floorArea,
      ),
      LabourLine(
        description: 'Mason labour — cement flooring / screed',
        unit: 'day',
        rate: kLabourMasonRate,
        when: (v) => !_isTile(v),
        qty: (v) => _r2(_crewDays(v)),
      ),
      LabourLine(
        description: 'Helper labour — cement flooring / screed',
        unit: 'day',
        rate: kLabourHelperRate,
        when: (v) => !_isTile(v),
        qty: (v) => _r2(_crewDays(v)),
      ),
    ],
    warnings: (v) => [
      if (_floorArea(v) <= 0) 'Enter flooring/screed area before running the Formula Engine',
      if (!_isTile(v) && _floorArea(v) > 0)
        'Cement flooring uses ${_fmtN(_floorThkMm(v))} mm, CM 1:${_fmtN(_floorRatio(v))}, '
            'dry factor 1.33 and ${_fmtN(_floorWaste(v))}% allowance. Verify site mix before procurement.',
    ],
  ),

  // ───────────── F07 Waterproofing ─────────────
  'F07': CategoryConfig(
    fields: const [
      DimensionField('area', 'Area (sqft)', hint: 'e.g. 1200'),
      DimensionField('surfaceType', 'Surface Type', options: [
        'Terrace / Roof',
        'Sunken Slab (toilet)',
        'Toilet floor',
        'External Wall',
      ]),
    ],
    materials: [
      MaterialLine(
        description: 'Liquid waterproofing membrane (2-coat)',
        isCode: 'IS 2645:2003',
        unit: 'kg',
        rate: Rate.liquidWp,
        qty: (v) => _n(v, 'area') * kSqftToSqm * 1.75,
      ),
      MaterialLine(
        description: 'Cement (protective screed)',
        isCode: 'IS 2645:2003',
        unit: 'bags',
        rate: Rate.cement,
        qty: (v) {
          final t = _s(v, 'surfaceType');
          final perSqm = (t.contains('Sunken') || t.contains('Toilet')) ? 0.65 : 0.23;
          return _n(v, 'area') * kSqftToSqm * perSqm;
        },
      ),
    ],
    labour: [
      LabourLine(
        description: 'Waterproofing labour',
        unit: 'sqft',
        rate: 3.5,
        qty: (v) => _n(v, 'area'),
      ),
    ],
    warnings: (v) => _s(v, 'surfaceType').startsWith('Terrace')
        ? ['Terrace: provide 1% slope to drains as per IS 2645']
        : [],
  ),

  // ───────────── F08 Paint & Putty ─────────────
  'F08': CategoryConfig(
    fields: const [
      DimensionField('wallArea', 'Total Wall Area (sqft)', hint: 'e.g. 3600'),
      DimensionField('doors', 'No. of Doors', hint: 'Deducted @ 21 sqft each'),
      DimensionField('windows', 'No. of Windows', hint: 'Deducted @ 12 sqft each'),
    ],
    materials: [
      MaterialLine(
        description: 'Wall putty (2-coat)',
        isCode: 'NBC 2016',
        unit: 'kg',
        rate: Rate.puttyKg,
        qty: (v) => _netPaint(v) / 14.5,
      ),
      MaterialLine(
        description: 'Primer (1-coat)',
        isCode: 'NBC 2016',
        unit: 'litre',
        rate: Rate.primerL,
        qty: (v) => _netPaint(v) / 130,
      ),
      MaterialLine(
        description: 'Interior emulsion (2-coat)',
        isCode: 'NBC 2016',
        unit: 'litre',
        rate: Rate.paintIntL,
        qty: (v) => _netPaint(v) / 90,
      ),
    ],
    labour: [
      LabourLine(
        description: 'Painting labour',
        unit: 'sqft',
        rate: Rate.labourPaintSqft,
        qty: _netPaint,
      ),
    ],
    warnings: (v) => _netPaint(v) <= 0 ? ['Paint: no paintable area — check wall area / door-window count'] : [],
  ),

  // ───────────── F09 RCC Slab (M20) ─────────────
  'F09': CategoryConfig(
    fields: const [
      DimensionField('length', 'Slab Length (ft)', hint: 'e.g. 20'),
      DimensionField('width', 'Slab Width (ft)', hint: 'e.g. 15'),
      DimensionField('depth', 'Slab Thickness (inches)', hint: 'e.g. 5'),
      DimensionField('wastage', 'Wastage %', hint: '2'),
    ],
    materials: [
      MaterialLine(
        descriptionBuilder: (v) =>
        'RCC M20 slab (${_fmtN(_num(v, 'depth', 5))}-inch) — volume (materials priced below)',
        description: 'RCC M20 slab — volume',
        isCode: 'IS 456:2000 Cl.24',
        unit: 'cum',
        rate: 0,
        qty: (v) => _r2(_slabVol(v)),
      ),
      ..._concreteLines(wetCum: _slabVol, mix: (_) => _m20, waste: (v) => _num(v, 'wastage', 2)),
      MaterialLine(
        description: 'Slab steel (1% of concrete volume × 7850 kg/cum)',
        isCode: 'IS 456:2000',
        unit: 'kg',
        rate: Rate.steelKg,
        qty: (v) => _slabVol(v) * kSteelDensity * 0.01,
      ),
    ],
    labour: [
      LabourLine(
        description: 'Shuttering & concrete labour',
        unit: 'sqft',
        rate: 45,
        qty: (v) => _n(v, 'length') * _n(v, 'width'),
      ),
    ],
  ),

  // ───────────── F10 RCC Column (M20) ─────────────
  'F10': CategoryConfig(
    fields: const [
      DimensionField('noOfColumns', 'No. of Columns', hint: 'e.g. 12'),
      DimensionField('height', 'Column Height (ft)', hint: 'e.g. 10'),
      DimensionField('size', 'Column Size', options: ['230x230mm', '300x300mm', '450x450mm']),
      DimensionField('wastage', 'Wastage %', hint: '2'),
    ],
    materials: [
      MaterialLine(
        description: 'RCC M20 columns — volume (materials priced below)',
        isCode: 'IS 456:2000 Cl.39',
        unit: 'cum',
        rate: 0,
        qty: (v) => _r2(_colVol(v)),
      ),
      ..._concreteLines(wetCum: _colVol, mix: (_) => _m20, waste: (v) => _num(v, 'wastage', 2)),
      MaterialLine(
        description: 'Column steel (2.5% of concrete volume)',
        isCode: 'IS 456:2000',
        unit: 'kg',
        rate: Rate.steelKg,
        qty: (v) => _colVol(v) * kSteelDensity * 0.025,
      ),
    ],
    labour: [
      LabourLine(
        description: 'Shuttering & concrete labour',
        unit: 'nos',
        rate: 1800,
        qty: (v) => _num(v, 'noOfColumns', 1),
      ),
    ],
  ),

  // ───────────── F11 RCC Beam (M20) ─────────────
  'F11': CategoryConfig(
    fields: const [
      DimensionField('noOfBeams', 'No. of Beams', hint: 'e.g. 10'),
      DimensionField('length', 'Beam Length (ft)', hint: 'e.g. 15'),
      DimensionField('width', 'Beam Width (mm)', hint: '230'),
      DimensionField('depth', 'Beam Depth (mm)', hint: '350'),
      DimensionField('wastage', 'Wastage %', hint: '2'),
    ],
    materials: [
      MaterialLine(
        description: 'RCC M20 beams — volume (materials priced below)',
        isCode: 'IS 456:2000 Cl.26',
        unit: 'cum',
        rate: 0,
        qty: (v) => _r2(_beamVol(v)),
      ),
      ..._concreteLines(wetCum: _beamVol, mix: (_) => _m20, waste: (v) => _num(v, 'wastage', 2)),
      MaterialLine(
        description: 'Beam steel (2% of concrete volume)',
        isCode: 'IS 456:2000',
        unit: 'kg',
        rate: Rate.steelKg,
        qty: (v) => _beamVol(v) * kSteelDensity * 0.02,
      ),
    ],
    labour: [
      LabourLine(
        description: 'Shuttering & concrete labour',
        unit: 'nos',
        rate: 1400,
        qty: (v) => _num(v, 'noOfBeams', 1),
      ),
    ],
  ),

  // ───────────── F12 Staircase (geometry-based) ─────────────
  'F12': CategoryConfig(
    fields: const [
      DimensionField('floors', 'No. of Floors Served', hint: 'e.g. 2'),
      DimensionField('floorHeight', 'Floor-to-Floor Height (mm)', hint: '3000'),
      DimensionField('riser', 'Riser Height (mm)', hint: '175 (ideal 150–175)'),
      DimensionField('tread', 'Tread Width (mm)', hint: '250 (ideal 250–300)'),
      DimensionField('width', 'Stair Width (ft)', hint: '3.5'),
    ],
    materials: [
      MaterialLine(
        descriptionBuilder: (v) =>
        'RCC M20 staircase (${_fmtN(_stRisers(v))} risers × ${_fmtN(_num(v, 'floors', 1))} floors) — volume',
        description: 'RCC M20 staircase — volume',
        isCode: 'IS 456:2000 Cl.33',
        unit: 'cum',
        rate: 0,
        qty: (v) => _r2(_stVol(v)),
      ),
      ..._concreteLines(wetCum: _stVol, mix: (_) => _m20, waste: (_) => 2),
      MaterialLine(
        description: 'Staircase steel (1% of concrete volume)',
        isCode: 'IS 456:2000',
        unit: 'kg',
        rate: Rate.steelKg,
        qty: (v) => _stVol(v) * kSteelDensity * 0.01,
      ),
      MaterialLine(
        description: 'Shuttering & formwork (soffit + risers + sides)',
        isCode: 'IS 456:2000',
        unit: 'sqft',
        rate: 35,
        qty: (v) => _stFormSqft(v),
      ),
    ],
    warnings: (v) {
      final blondel = 2 * _stActRiserMm(v) + _num(v, 'tread', 250);
      return [
        'Blondel check: 2R+T = ${blondel.round()}mm (ideal 550–650mm)'
            '${blondel < 550 || blondel > 650 ? ' — OUT OF RANGE, adjust riser/tread' : ' — OK'}',
        'Staircase volume assumes a 150 mm waist slab; landings are not included.',
      ];
    },
  ),

  // ───────────── F13 Drainage & Plumbing ─────────────
  'F13': CategoryConfig(
    fields: const [
      DimensionField('pipeLength', 'Total Pipe Length (mtr)', hint: 'e.g. 40'),
      DimensionField('dia', 'Pipe Diameter (mm)',
          options: ['75mm', '100mm (standard)', '150mm (main drain)']),
    ],
    materials: [
      MaterialLine(
        description: 'PVC pipe (drainage)',
        descriptionBuilder: (v) => 'PVC pipe ${_fmtN(_dia(v))}mm dia (drainage)',
        isCode: 'IS 1742:1983',
        unit: 'mtr',
        rateBuilder: _pipeRate,
        qty: (v) => _n(v, 'pipeLength'),
      ),
      MaterialLine(
        description: 'Pipe fittings & junctions (15%)',
        isCode: 'IS 1742:1983',
        unit: 'lot',
        when: (v) => _n(v, 'pipeLength') > 0,
        rateBuilder: (v) => (_n(v, 'pipeLength') * _pipeRate(v) * 0.15).ceilToDouble(),
        qty: (_) => 1,
      ),
    ],
    labour: [
      LabourLine(
        description: 'Plumbing labour',
        unit: 'mtr',
        rate: Rate.labourPlumbingM,
        qty: (v) => _n(v, 'pipeLength'),
      ),
    ],
    warnings: (v) => _n(v, 'pipeLength') > 0
        ? [
      'Required fall over ${_fmtN(_n(v, 'pipeLength'))} m pipe: '
          '${(_n(v, 'pipeLength') * 1000 / _gradient(v)).ceil()} mm (gradient 1:${_fmtN(_gradient(v))})'
    ]
        : [],
  ),

  // ───────────── F14 Septic & Water Tank ─────────────
  'F14': CategoryConfig(
    fields: const [
      DimensionField('persons', 'No. of Persons (occupants)', hint: 'e.g. 5'),
      DimensionField('lpcd', 'Water Demand (LPCD)', hint: '135 litres/person/day'),
    ],
    materials: [
      MaterialLine(
        description: 'Septic tank',
        descriptionBuilder: (v) => 'Septic tank (${_fmtN(_septicL(v))} L, IS 2470)',
        isCode: 'IS 2470:1985',
        unit: 'nos',
        rateBuilder: (v) => _septicL(v) * 8,
        qty: (_) => 1,
      ),
      MaterialLine(
        description: 'Overhead tank',
        descriptionBuilder: (v) => 'Overhead tank (${_fmtN(_ohtL(v))} L = 1/3 daily demand)',
        isCode: 'IS 2470:1985',
        unit: 'nos',
        rateBuilder: (v) => _ohtL(v) * 6,
        qty: (_) => 1,
      ),
      MaterialLine(
        description: 'Underground sump',
        descriptionBuilder: (v) => 'Underground sump (${_fmtN(_sumpL(v))} L = 2/3 daily demand)',
        isCode: 'IS 2470:1985',
        unit: 'nos',
        rateBuilder: (v) => _sumpL(v) * 5,
        qty: (_) => 1,
      ),
    ],
    labour: [
      LabourLine(
        description: 'Plumbing connections & labour',
        unit: 'lot',
        rate: 18000,
        qty: (_) => 1,
      ),
    ],
  ),

  // ───────────── F15 Earthwork ─────────────
  'F15': CategoryConfig(
    fields: const [
      DimensionField('length', 'Length (ft)', hint: 'e.g. 30'),
      DimensionField('width', 'Width (ft)', hint: 'e.g. 40'),
      DimensionField('depth', 'Depth (ft)', hint: 'e.g. 3'),
    ],
    materials: [
      MaterialLine(
        description: 'Site excavation',
        isCode: 'IS 3764:1992',
        unit: 'cum',
        rate: 600,
        qty: (v) => _r2(_n(v, 'length') * _n(v, 'width') * _num(v, 'depth', 3) * kCftToCum),
      ),
      MaterialLine(
        description: 'Lorry trips (loose soil, +10% swell)',
        isCode: '—',
        unit: 'nos',
        rate: 1800,
        qty: (v) => _n(v, 'length') * _n(v, 'width') * _num(v, 'depth', 3) * kCftToCum * 1.1 / kLorryCum,
      ),
      MaterialLine(
        description: 'Compaction (200mm layers)',
        isCode: 'IS 2720',
        unit: 'cum',
        rate: 200,
        qty: (v) => _r2(_n(v, 'length') * _n(v, 'width') * _num(v, 'depth', 3) * kCftToCum * 0.8),
      ),
    ],
  ),

  // ───────────── F16 Electrical Load ─────────────
  'F16': CategoryConfig(
    fields: const [
      DimensionField('lights', 'No. of Light Points (18 W each)', hint: 'e.g. 30'),
      DimensionField('fans', 'No. of Fans (75 W each)', hint: 'e.g. 12'),
      DimensionField('ac', 'No. of ACs, 1.5 T (1500 W each)', hint: 'e.g. 4'),
      DimensionField('geysers', 'No. of Geysers (2000 W each)', hint: 'e.g. 3'),
    ],
    materials: [
      MaterialLine(
        description: 'Main MCB',
        descriptionBuilder: (v) => 'Main MCB (${_fmtN(_mcbA(v))}A rated, ${_fmtN(_demandW(v))}W demand)',
        isCode: 'IS 732:1989',
        unit: 'nos',
        rate: 850,
        when: (v) => _totalW(v) > 0,
        qty: (_) => 1,
      ),
      MaterialLine(
        description: 'Main cable',
        descriptionBuilder: (v) => 'Main cable (${_cableSqmm(v)} sqmm copper)',
        isCode: 'IS 732:1989',
        unit: 'mtr',
        when: (v) => _totalW(v) > 0,
        rateBuilder: (v) => Rate.cablePerM[_cableSqmm(v)]!,
        qty: (_) => 20,
      ),
      MaterialLine(
        description: 'Distribution board (8-way MCB)',
        isCode: 'IS 732:1989',
        unit: 'nos',
        rate: 2800,
        when: (v) => _totalW(v) > 0,
        qty: (v) => (_currentA(v) / 20).ceilToDouble(),
      ),
    ],
    labour: [
      LabourLine(
        description: 'Electrical wiring labour',
        unit: 'point',
        rate: 650,
        qty: (v) => _n(v, 'lights') + _n(v, 'fans') + _n(v, 'ac') * 2 + _n(v, 'geysers'),
      ),
    ],
    warnings: (v) => [
      if (_totalW(v) > 8000) 'High load — consult licensed electrician for detailed electrical BOQ',
      if (_currentA(v) > 100) 'Demand current exceeds 100 A — three-phase supply required',
    ],
  ),

  // ───────────── F17 AAC / Hollow Block ─────────────
  'F17': CategoryConfig(
    fields: const [
      DimensionField('length', 'Wall Length (ft)', hint: 'e.g. 40'),
      DimensionField('height', 'Wall Height (ft)', hint: 'e.g. 10'),
      DimensionField('blockSize', 'Block Size',
          options: ['AAC 600x200x200mm (8 in)', 'AAC 600x100x200mm (4 in)']),
    ],
    materials: [
      MaterialLine(
        description: 'AAC blocks',
        descriptionBuilder: (v) => 'AAC blocks (${_aac100(v) ? '600×100×200' : '600×200×200'}mm, +5% wastage)',
        isCode: 'IS 2185 Pt.3',
        unit: 'nos',
        rate: Rate.aac,
        qty: (v) => _n(v, 'length') * _n(v, 'height') * kSqftToSqm * 8.33 * 1.05,
      ),
      MaterialLine(
        description: 'Thin-bed mortar / cement',
        isCode: 'IS 2185 Pt.3',
        unit: 'bags',
        rate: Rate.cement,
        qty: (v) =>
        _n(v, 'length') * _n(v, 'height') * kSqftToSqm * (_aac100(v) ? 0.1 : 0.2) * (_aac100(v) ? 0.50 : 0.87),
      ),
      MaterialLine(
        description: 'Sand',
        isCode: 'IS 2185 Pt.3',
        unit: 'cft',
        rate: Rate.sandM,
        qty: (v) =>
        _n(v, 'length') * _n(v, 'height') * kSqftToSqm * (_aac100(v) ? 0.1 : 0.2) * (_aac100(v) ? 2.10 : 4.26),
      ),
    ],
    labour: [
      LabourLine(
        description: 'Masonry labour (AAC)',
        unit: 'sqft',
        rate: 8,
        qty: (v) => _n(v, 'length') * _n(v, 'height'),
      ),
    ],
  ),

  // ───────────── F18 Thumb Rules (full building) ─────────────
  // Per sqft built-up: cement 0.4 bag, sand 1.8 cft, aggregate 1.35 cft, steel 4.5 kg.
  'F18': CategoryConfig(
    fields: const [
      DimensionField('builtUpArea', 'Total Built-Up Area (sqft)', hint: 'e.g. 2400'),
    ],
    materials: [
      MaterialLine(
        description: 'OPC 53 Cement (thumb rule 0.4 bags/sqft)',
        isCode: 'BN Datta',
        unit: 'bags',
        rate: Rate.cement,
        qty: (v) => _n(v, 'builtUpArea') * 0.4,
      ),
      MaterialLine(
        description: 'River sand / M-Sand (1.8 cft/sqft)',
        isCode: 'BN Datta',
        unit: 'cft',
        rate: Rate.sandM,
        qty: (v) => _n(v, 'builtUpArea') * 1.8,
      ),
      MaterialLine(
        description: '20mm aggregate (1.35 cft/sqft)',
        isCode: 'BN Datta',
        unit: 'cft',
        rate: Rate.agg20,
        qty: (v) => _n(v, 'builtUpArea') * 1.35,
      ),
      MaterialLine(
        description: 'Steel Fe500 (4.5 kg/sqft thumb rule)',
        isCode: 'BN Datta',
        unit: 'MT',
        rate: Rate.steelMT,
        qty: (v) => _r2(_n(v, 'builtUpArea') * 4.5 / 1000),
      ),
    ],
    warnings: (_) => ['Thumb rule estimates — use category-wise formulas for accuracy'],
  ),

  // ───────────── F19 Compound Wall (9 in brick) ─────────────
  'F19': CategoryConfig(
    fields: const [
      DimensionField('length', 'Total Length (ft)', hint: 'e.g. 100'),
      DimensionField('height', 'Wall Height (ft)', hint: 'e.g. 5'),
    ],
    materials: [
      MaterialLine(
        description: 'Bricks (+10% wastage)',
        isCode: 'IS 2212:1991',
        unit: 'nos',
        rate: Rate.brick,
        qty: (v) => _cwVol(v) * 500 * 1.1,
      ),
      MaterialLine(
        description: 'Cement (1:6 mortar)',
        isCode: 'IS 2212:1991',
        unit: 'bags',
        rate: Rate.cement,
        qty: (v) => _cwVol(v) * 0.3 * (1 / 7) / kBagCum,
      ),
      MaterialLine(
        description: 'River sand (1:6 mortar)',
        isCode: 'IS 2116:1980',
        unit: 'cft',
        rate: Rate.sandRiver,
        qty: (v) => _cwVol(v) * 0.3 * (6 / 7) * 35.31,
      ),
      MaterialLine(
        description: 'Coping / top finish',
        isCode: 'IRC SP 72',
        unit: 'rft',
        rate: 180,
        qty: (v) => _num(v, 'length', 0),
      ),
    ],
    labour: [
      LabourLine(
        description: 'Compound wall masonry labour',
        unit: 'cum',
        rate: kLabourMasonRate * 2,
        qty: _cwVol,
      ),
    ],
    warnings: (_) => ['Compound wall excludes foundation, plinth beam, pillars and plaster — add via F05/F02/F03'],
  ),
  'RC20': _rateCardConfig('False Ceiling', kRcFalseCeiling),
  'RC21': _rateCardConfig('Gypsum Partition', kRcGypsumPartition),
  'RC22': _rateCardConfig('Fabrication', kRcFabrication),
  'RC23': _rateCardConfig('Roofing', kRcRoofing),
  'RC24': _rateCardConfig('Misc. Interior Civil Works', kRcMisc),
};

CategoryConfig configFor(String id) {
  return kCategoryConfigs[id] ??
      CategoryConfig(
        fields: [DimensionField('quantity', 'Quantity', hint: 'e.g. 100')],
        materials: [
          MaterialLine(
            description: '${kCategoryById[id]?.name ?? id} — configure rate card',
            isCode: '—',
            unit: 'unit',
            rate: 0,
            qty: (v) => _n(v, 'quantity'),
          ),
        ],
      );
}

// ───────────────────────── BOQ result model ─────────────────────────
class BoqLineResult {
  const BoqLineResult(this.description, this.isCode, this.unit, this.qty, this.rate);
  final String description;
  final String isCode;
  final String unit;
  final double qty;
  final double rate;
  double get amount => qty * rate;
}

class LabourRowResult {
  const LabourRowResult(this.categoryName, this.description, this.unit, this.qty, this.rate);
  final String categoryName;
  final String description;
  final String unit;
  final double qty;
  final double rate;
  double get amount => qty * rate;
}

class BoqSectionResult {
  const BoqSectionResult(this.categoryId, this.title, this.lines);
  final String categoryId;
  final String title;
  final List<BoqLineResult> lines;
  double get subtotal => lines.fold(0.0, (s, l) => s + l.amount);
}

class BoqResult {
  const BoqResult(this.sections, this.labourRows, this.warnings);
  final List<BoqSectionResult> sections;
  final List<LabourRowResult> labourRows;
  final List<String> warnings;

  double get materialTotal => sections.fold(0.0, (s, c) => s + c.subtotal);
  double get labourTotal => labourRows.fold(0.0, (s, l) => s + l.amount);
  double get grandTotal => materialTotal + labourTotal;
}

Map<String, String> _withDefaults(CategoryConfig cfg, Map<String, String> raw) {
  final out = Map<String, String>.from(raw);
  for (final f in cfg.fields) {
    if (f.isDropdown && (out[f.key] ?? '').isEmpty) out[f.key] = f.options!.first;
  }
  return out;
}

/// Materials bought in whole units are rounded UP (a half bag / half brick
/// cannot be purchased). Measured quantities (cum, MT, mtr, sqft…) keep decimals.
const Set<String> _wholeUnits = {'bags', 'nos', 'cft', 'kg', 'litre'};

double _roundQty(String unit, double qty) {
  if (qty <= 0) return 0;
  if (_wholeUnits.contains(unit)) return (qty - 1e-9).ceilToDouble();
  return _r2(qty);
}

BoqResult computeBoq(
    Set<String> selected,
    Map<String, Map<String, String>> values,
    ) {
  final sections = <BoqSectionResult>[];
  final labourRows = <LabourRowResult>[];
  final warnings = <String>[];

  for (final cat in kCategories.where((c) => selected.contains(c.id))) {
    final cfg = configFor(cat.id);
    final v = _withDefaults(cfg, values[cat.id] ?? const {});

    final lines = cfg.materials.where((m) => m.applies(v)).map((m) {
      final unit = m.unitFor(v);
      final q = m.qty(v);
      return BoqLineResult(
        m.descriptionFor(v),
        m.isCode,
        unit,
        m.exact ? _r2(q) : _roundQty(unit, q),
        m.rateFor(v),
      );
    }).toList();
    sections.add(BoqSectionResult(cat.id, cat.name, lines));

    for (final l in cfg.labour.where((l) => l.applies(v))) {
      labourRows.add(LabourRowResult(cat.name, l.description, l.unit, _r2(l.qty(v)), l.rate));
    }

    for (final w in cfg.warnings?.call(v) ?? const <String>[]) {
      if (!warnings.contains(w)) warnings.add(w);
    }
  }

  return BoqResult(sections, labourRows, warnings);
}

// ───────────────────────── Formatting helpers ─────────────────────────
String _formatIndian(int n) {
  final neg = n < 0;
  var s = n.abs().toString();
  if (s.length <= 3) return (neg ? '-' : '') + s;
  final last3 = s.substring(s.length - 3);
  var rest = s.substring(0, s.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) parts.insert(0, rest);
  return (neg ? '-' : '') + '${parts.join(',')},$last3';
}

String inr(num value) => '₹${_formatIndian(value.round())}';

/// Quantity/rate display: whole numbers without decimals (3,504),
/// otherwise up to 2 decimals with trailing zeros trimmed (3.19).
String fmtQty(double q) {
  final r = (q * 100).round() / 100;
  if (r == r.roundToDouble()) return _formatIndian(r.round());
  final parts = r.toStringAsFixed(2).split('.');
  final frac = parts[1].replaceFirst(RegExp(r'0+$'), '');
  return '${_formatIndian(int.parse(parts[0]))}.$frac';
}

// ───────────────────────── Page ─────────────────────────
class CostCalculatorPage extends StatefulWidget {
  const CostCalculatorPage({
    super.key,
    required this.appState,
    required this.boqState,
    this.initialProjectId,
    this.onNext,
  });

  final AppState appState;
  final BoqState boqState;

  /// Optional: pre-select a project (e.g. when opened from a project card).
  final String? initialProjectId;

  final void Function(ProjectRecord project, List<WorkCategory> categories)? onNext;

  @override
  State<CostCalculatorPage> createState() => _CostCalculatorPageState();
}

class _VersionEntry {
  _VersionEntry(this.code, this.version, this.total, this.status, this.generated);
  final String code;
  final String version;
  final double total;
  final String status;
  final DateTime generated;
}

class _CostCalculatorPageState extends State<CostCalculatorPage> {
  AppState get _app => widget.appState;
  String? _draftId;
  String? _projectId;
  bool _exporting = false;
  ProjectRecord? get _project {
    for (final p in _app.apiProjects) {
      if (p.id == _projectId) return p;
    }
    return null;
  }

  int _step = 0;
  late final Set<String> _selected = _p1Ids();

  // Step 2
  final Map<String, Map<String, String>> _values = {};
  final Map<String, TextEditingController> _controllers = {};

  // Step 3/4
  BoqResult? _boq;

  // Step 5
  String _approver = '';
  String? _approvedBy;
  final TextEditingController _notesCtrl = TextEditingController();
  bool _approved = false;
  DateTime? _approvedAt;
  int _versionNumber = 1;
  final Map<String, List<_VersionEntry>> _history = {}; // per project id
  List<_VersionEntry> get _versionHistory => _history[_projectId] ?? const [];

  static Set<String> _p1Ids() =>
      kCategories.where((c) => c.phase == 'P1').map((c) => c.id).toSet();

  List<String> get _approvers {
    final names = <String>{};
    final me = _app.currentUser;
    if (me != null && me.name.isNotEmpty) names.add(me.name);
    for (final u in _app.users) {
      if (u.active && u.role.name == 'admin' && u.name.isNotEmpty) names.add(u.name);
    }
    return names.isEmpty ? ['Admin'] : names.toList();
  }

  String get _effectiveApprover =>
      _approvers.contains(_approver) ? _approver : _approvers.first;

  String get _boqCode {
    final code = _project?.projectCode;
    final base = (code != null && code.isNotEmpty) ? code : 'DRAFT';
    return 'BOQ-$base-${_versionNumber.toString().padLeft(3, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _app.addListener(_syncProject);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProjects());
  }

  @override
  void dispose() {
    _app.removeListener(_syncProject);
    for (final c in _controllers.values) {
      c.dispose();
    }
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProjects() async {
    await _app.fetchProjects(query: {'isActive': true, 'limit': 100});
    _syncProject();
  }

  /// Keeps the selection valid: picks a project when none is chosen, or the
  /// next available one if the chosen project disappears from the list.
  void _syncProject() {
    if (!mounted) return;
    final list = _app.apiProjects;
    if (list.isEmpty) return;
    if (_projectId != null && list.any((p) => p.id == _projectId)) return;
    final pick = list.firstWhere(
          (p) => p.id == widget.initialProjectId,
      orElse: () => list.first,
    );
    setState(() {
      _projectId = pick.id;
      _resetCalculation();
    });
  }

  /// Pre-fills built-up area fields from the selected project.
  void _prefillFromProject() {
    final area = _project?.builtUpArea ?? 0;
    if (area <= 0) return;
    final text = area == area.roundToDouble() ? area.toStringAsFixed(0) : area.toString();
    for (final id in const ['F04', 'F18']) {
      _values.putIfAbsent(id, () => {})['builtUpArea'] = text;
    }
  }

  void _resetCalculation() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    _draftId = null;

    _controllers.clear();
    _values.clear();
    _selected
      ..clear()
      ..addAll(_p1Ids());
    _boq = null;
    _approved = false;
    _approvedAt = null;
    _approvedBy = null;
    _notesCtrl.clear();
    _step = 0;
    _versionNumber = widget.boqState.savedDrafts
        .where((d) => d.project.id == _projectId)
        .length +
        1;
    _prefillFromProject();
  }

  TextEditingController _ctrl(String catId, String key) {
    final mapKey = '$catId::$key';
    return _controllers.putIfAbsent(mapKey, () {
      final initial = _values[catId]?[key] ?? '';
      final c = TextEditingController(text: initial);
      c.addListener(() {
        _values.putIfAbsent(catId, () => {})[key] = c.text;
      });
      return c;
    });
  }

  void _setDropdown(String catId, String key, String value) {
    setState(() => _values.putIfAbsent(catId, () => {})[key] = value);
  }

  void _toggle(String id) => setState(() {
    _selected.contains(id) ? _selected.remove(id) : _selected.add(id);
  });

  void _selectAll() =>
      setState(() => _selected..clear()..addAll(kCategories.map((c) => c.id)));

  void _p1Only() => setState(() => _selected
    ..clear()
    ..addAll(_p1Ids()));

  void _clear() => setState(_selected.clear);

  Future<void> _changeProject(String id) async {
    if (id == _projectId) return;
    if (_step > 0 && !_approved) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Switch project?'),
          content: const Text('Your current calculation will be discarded.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Switch')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() {
      _projectId = id;
      _resetCalculation();
    });
  }

  void _newCalculation() {
    setState(_resetCalculation);
    _snack('Started a new calculation');
  }

  void _goToDimensions() {
    final project = _project;
    if (project == null) return;
    final chosen = kCategories.where((c) => _selected.contains(c.id)).toList();
    widget.onNext?.call(project, chosen);
    setState(() => _step = 1);
    _snack('${chosen.length} categories saved. Ready for dimensions.');
  }

  Future<void> _runFormulaEngine() async {
    final project = _project;
    if (project == null) return;
    final result = computeBoq(_selected, _values);
    final draft = _buildDraft(result, project); // reuses _draftId on re-run
    setState(() {
      _boq = result;
      _step = 3;
    });
    await widget.boqState.upsertDraft(draft);
  }

  void _approveBoq() {
    final boq = _boq;
    final pid = _projectId;
    if (boq == null || pid == null) return;
    final by = _effectiveApprover;
    final id = _draftId;
    if (id != null) widget.boqState.setDraftStatus(id, BoqStatus.approved);
    setState(() {
      _approved = true;
      _approvedAt = DateTime.now();
      _approvedBy = by;
      _history.putIfAbsent(pid, () => []).add(_VersionEntry(
        _boqCode,
        'v$_versionNumber',
        boq.grandTotal,
        'Approved',
        DateTime.now(),
      ));
      _step = 5;
    });
    _snack('BOQ approved and locked.');
  }


  /// Uses the saved (approved) draft when available so the file matches what
  /// the BOQ Viewer would export; falls back to rebuilding from current inputs.
  BoqDraft? _draftForExport() {
    final project = _project;
    if (project == null) return null;

    final id = _draftId;
    if (id != null) {
      for (final d in widget.boqState.savedDrafts) {
        if (d.id == id) return d;
      }
    }
    final result = _boq ?? computeBoq(_selected, _values);
    return _buildDraft(result, project);
  }

  Future<void> _export(String kind) async {
    if (_exporting) return;
    final draft = _draftForExport();
    if (draft == null) return;

    final pdf = kind == 'PDF';
    setState(() => _exporting = true);
    try {
      final bytes = pdf ? await buildBoqPdf(draft) : buildBoqExcel(draft);
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save BOQ',
        fileName: boqFileName(draft, pdf ? 'pdf' : 'xlsx'),
        bytes: bytes, // required on Android/iOS
      );
      if (!mounted) return;
      if (path != null) _snack('${pdf ? 'PDF' : 'Excel'} saved');
    } catch (e) {
      debugPrint('export error: $e');
      if (mounted) _snack('Could not export the BOQ.');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }
  void _snack(String msg) {
    final m = ScaffoldMessenger.of(context);
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(
      content: Text(msg),
      behavior: SnackBarBehavior.floating,
      backgroundColor: CmColors.navyDeep,
      duration: const Duration(milliseconds: 2400),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _app,
      builder: (context, _) {
        final wide = MediaQuery.sizeOf(context).width >= 860;
        final project = _project;

        return Container(
          color: CmColors.bg,
          child: Column(
            children: [
              _TopBar(
                wide: wide,
                projects: _app.apiProjects,
                projectId: _projectId,
                loading: _app.isLoadingProjects,
                error: _app.projectsError,
                onProject: _changeProject,
                onRefresh: _loadProjects,
                onNew: _newCalculation,
              ),
              if (project == null)
                Expanded(
                  child: _NoProjectState(
                    loading: _app.isLoadingProjects,
                    error: _app.projectsError,
                    onRetry: _loadProjects,
                  ),
                )
              else ...[
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(wide ? 24 : 14, 20, wide ? 24 : 14, 16),
                    child: Column(
                      children: [
                        _StepBar(current: _step),
                        const SizedBox(height: 16),
                        _buildBody(wide, project),
                      ],
                    ),
                  ),
                ),
                if (_step == 0)
                  _FooterBar(
                    hint: _selected.isEmpty ? 'Select at least one category to continue.' : null,
                    enabled: _selected.isNotEmpty,
                    onNext: _goToDimensions,
                    wide: wide,
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(bool wide, ProjectRecord project) {
    switch (_step) {
      case 0:
        return _CategoryPanel(
          selected: _selected,
          onToggle: _toggle,
          onSelectAll: _selectAll,
          onP1Only: _p1Only,
          onClear: _clear,
        );
      case 1:
        return _DimensionsStep(
          wide: wide,
          categories: kCategories.where((c) => _selected.contains(c.id)).toList(),
          ctrlFor: _ctrl,
          valueFor: (cat, key) => _values[cat]?[key],
          onDropdownChanged: _setDropdown,
          onBack: () => setState(() => _step = 0),
          onRun: _runFormulaEngine,
        );
      case 2:
      case 3:
        return _BoqViewerStep(
          wide: wide,
          result: _boq ?? computeBoq(_selected, _values),
          boqCode: _boqCode,
          version: 'v$_versionNumber',
          areaSqft: (project.builtUpArea ?? 0).toDouble(),
          onEditInputs: () => setState(() => _step = 1),
          onSendForApproval: () => setState(() => _step = 4),
        );
      case 4:
        return _ApproveStep(
          result: _boq ?? computeBoq(_selected, _values),
          boqCode: _boqCode,
          version: 'v$_versionNumber',
          categoriesCount: _selected.length,
          approver: _effectiveApprover,
          approvers: _approvers,
          onApproverChanged: (v) => setState(() => _approver = v),
          notesController: _notesCtrl,
          onApprove: _approveBoq,
        );
      case 5:
        return _ExportStep(
          approved: _approved,
          approvedBy: _approvedBy ?? _effectiveApprover,
          approvedAt: _approvedAt,
          project: project.projectName.trim().replaceAll(RegExp(r'\s+'), '_'),
          boqCode: _boqCode,
          version: 'v$_versionNumber',
          versionHistory: _versionHistory,
          exporting: _exporting,
          onDownload: _export,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  BoqDraft _buildDraft(BoqResult r, ProjectRecord p) {
    final results = <BoqCategoryResult>[
      for (final s in r.sections)
        BoqCategoryResult(
          categoryId: s.categoryId,
          categoryName: s.title,
          isCode: kCategoryById[s.categoryId]?.standard ?? '—',
          items: [
            for (final l in s.lines)
              BoqLineItem(
                description: l.description,
                unit: l.unit,
                qty: l.qty,
                rate: l.rate,
                amount: l.amount,
                isRef: l.isCode,
              ),
            // labour rows are tagged with the category name in computeBoq()
            for (final lr in r.labourRows.where((x) => x.categoryName == s.title))
              BoqLineItem(
                description: '${lr.description} (labour)',
                unit: lr.unit,
                qty: lr.qty,
                rate: lr.rate,
                amount: lr.amount,
                isRef: '-',
              ),
          ],
        ),
    ];

    final selectedIds =
    kCategories.where((c) => _selected.contains(c.id)).map((c) => c.id).toList();

    return BoqDraft(
      id: _draftId ??= 'boq${DateTime.now().millisecondsSinceEpoch}',
      project: ProjectRef(
        id: p.id,
        code: p.projectCode ?? '—',
        name: p.projectName,
        areaSqft: (p.builtUpArea ?? 0).toDouble(),
      ),
      version: 'v$_versionNumber',
      selectedCategoryIds: selectedIds,
      dimensionValues: {
        for (final id in selectedIds)
          id: Map<String, dynamic>.from(
              _withDefaults(configFor(id), _values[id] ?? const {})),
      },
      results: results,
      status: BoqStatus.draft,
      generatedDate: DateTime.now(),
    );
  }
}

// ───────────────────────── Top bar ─────────────────────────
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.wide,
    required this.projects,
    required this.projectId,
    required this.loading,
    required this.error,
    required this.onProject,
    required this.onRefresh,
    required this.onNew,
  });

  final bool wide;
  final List<ProjectRecord> projects;
  final String? projectId;
  final bool loading;
  final String? error;
  final ValueChanged<String> onProject;
  final VoidCallback onRefresh;
  final VoidCallback onNew;

  ProjectRecord? get _selected {
    for (final p in projects) {
      if (p.id == projectId) return p;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final sel = _selected;
    final subtitle = sel == null
        ? 'CivilMind Pro'
        : 'CivilMind Pro · ${sel.projectCode ?? '—'} · ${sel.projectName}';

    final titles = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(subtitle,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: CmColors.muted)),
        const SizedBox(height: 2),
        const Text('Cost Calculator',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: CmColors.text)),
      ],
    );

    Widget picker;
    if (loading && projects.isEmpty) {
      picker = const SizedBox(
        height: 38,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 10),
            Text('Loading projects…', style: TextStyle(fontSize: 13, color: CmColors.muted)),
          ],
        ),
      );
    } else if (projects.isEmpty) {
      picker = Text(
        error ?? 'No projects found',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 13, color: error != null ? CmColors.warnText : CmColors.muted),
      );
    } else {
      picker = Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: CmColors.surface,
          border: Border.all(color: CmColors.border),
          borderRadius: BorderRadius.circular(8),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: sel?.id,
            hint: const Text('Select project', style: TextStyle(fontSize: 13)),
            isExpanded: true,
            isDense: true,
            style: const TextStyle(fontSize: 13, color: CmColors.text),
            items: [
              for (final p in projects)
                DropdownMenuItem(
                  value: p.id,
                  child: Text('${p.projectCode ?? '—'} — ${p.projectName}'),
                ),
            ],
            onChanged: (v) => v == null ? null : onProject(v),
          ),
        ),
      );
    }

    final refreshBtn = IconButton(
      onPressed: onRefresh,
      icon: const Icon(Icons.refresh, size: 20),
      tooltip: 'Reload projects',
    );

    final newBtn = OutlinedButton.icon(
      onPressed: onNew,
      icon: const Icon(Icons.restart_alt_rounded, size: 16),
      label: const Text('New Calculation'),
      style: OutlinedButton.styleFrom(
        foregroundColor: CmColors.text,
        backgroundColor: CmColors.surface,
        side: const BorderSide(color: CmColors.border),
        minimumSize: const Size(0, 38),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
      ),
    );

    return Container(
      decoration: const BoxDecoration(
        color: CmColors.surface,
        border: Border(bottom: BorderSide(color: CmColors.border)),
      ),
      padding: EdgeInsets.symmetric(horizontal: wide ? 24 : 12, vertical: 10),
      child: wide
          ? Row(
        children: [
          Expanded(child: titles),
          const SizedBox(width: 16),
          SizedBox(width: 340, child: picker),
          refreshBtn,
          const SizedBox(width: 8),
          newBtn,
        ],
      )
          : Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          titles,
          const SizedBox(height: 10),
          picker,
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              refreshBtn,
              const SizedBox(width: 4),
              Expanded(child: newBtn),
            ],
          ),
        ],
      ),
    );
  }
}

class _NoProjectState extends StatelessWidget {
  const _NoProjectState({required this.loading, required this.error, required this.onRetry});
  final bool loading;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (loading) {
      child = const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 12),
          Text('Loading your projects…', style: TextStyle(color: CmColors.muted)),
        ],
      );
    } else if (error != null) {
      child = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 40, color: CmColors.faint),
          const SizedBox(height: 10),
          Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: CmColors.muted)),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      );
    } else {
      child = const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.folder_open_outlined, size: 40, color: CmColors.faint),
          SizedBox(height: 10),
          Text('No projects yet', style: TextStyle(fontWeight: FontWeight.w600, color: CmColors.text)),
          SizedBox(height: 4),
          Text('Create a project first, then come back to run a cost calculation.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: CmColors.muted)),
        ],
      );
    }
    return Center(
      child: Padding(padding: const EdgeInsets.all(24), child: child),
    );
  }
}

// ───────────────────────── Stepper ─────────────────────────
class _StepBar extends StatelessWidget {
  const _StepBar({required this.current});
  final int current;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      decoration: _cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < kSteps.length; i++) Expanded(child: _stepItem(i)),
        ],
      ),
    );
  }

  Widget _stepItem(int i) {
    final done = i < current;
    final isCurrent = i == current;
    final filled = done || isCurrent;

    Color line(bool on) => on ? CmColors.navy : CmColors.border;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                  height: 2,
                  color: i == 0 ? Colors.transparent : line(i <= current)),
            ),
            Container(
              width: 27,
              height: 27,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled ? CmColors.navy : CmColors.surface,
                border: Border.all(
                    color: filled ? CmColors.navy : CmColors.border, width: 2),
                boxShadow: isCurrent
                    ? const [
                  BoxShadow(
                      color: Color(0x2612305F),
                      spreadRadius: 4,
                      blurRadius: 0)
                ]
                    : null,
              ),
              child: done
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : Text('${i + 1}',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: filled ? Colors.white : CmColors.muted)),
            ),
            Expanded(
              child: Container(
                  height: 2,
                  color: i == kSteps.length - 1
                      ? Colors.transparent
                      : line(i < current)),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          kSteps[i],
          textAlign: TextAlign.center,
          maxLines: 3,
          style: TextStyle(
            fontSize: 10,
            height: 1.2,
            color: isCurrent ? CmColors.text : CmColors.muted,
            fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

// ───────────────────────── Step 1: Category panel ─────────────────────────
class _CategoryPanel extends StatelessWidget {
  const _CategoryPanel({
    required this.selected,
    required this.onToggle,
    required this.onSelectAll,
    required this.onP1Only,
    required this.onClear,
  });

  final Set<String> selected;
  final ValueChanged<String> onToggle;
  final VoidCallback onSelectAll;
  final VoidCallback onP1Only;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.checklist_rounded, size: 18, color: CmColors.teal),
                  SizedBox(width: 8),
                  Text('Select Work Categories',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: CmColors.text)),
                ],
              ),
              Text('${selected.length} of ${kCategories.length} selected',
                  style: const TextStyle(fontSize: 12, color: CmColors.muted)),
              _ChipButton('Select All', onSelectAll),
              _ChipButton('P1 Only', onP1Only),
              _ChipButton('Clear', onClear),
            ],
          ),
          const SizedBox(height: 12),
          const _InfoBanner(
            'Select the categories relevant to this project. P1 = Phase 1 '
                'formulas (recommended to start). Each category will have a '
                'dimension input form on the next step.',
          ),
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, c) {
            final cols = c.maxWidth >= 900 ? 4 : (c.maxWidth >= 620 ? 3 : 2);
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: kCategories.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 104,
              ),
              itemBuilder: (_, i) {
                final cat = kCategories[i];
                return _CategoryCard(
                  category: cat,
                  selected: selected.contains(cat.id),
                  onTap: () => onToggle(cat.id),
                );
              },
            );
          }),
        ],
      ),
    );
  }
}

class _ChipButton extends StatelessWidget {
  const _ChipButton(this.label, this.onTap);
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: CmColors.text,
        side: const BorderSide(color: CmColors.border),
        minimumSize: const Size(0, 30),
        padding: const EdgeInsets.symmetric(horizontal: 11),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      child: Text(label),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Container(
        color: CmColors.infoBg,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 3, color: CmColors.infoBar),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(Icons.info_outline,
                            size: 15, color: CmColors.infoText),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(message,
                            style: const TextStyle(
                                fontSize: 12.5,
                                height: 1.4,
                                color: CmColors.infoText)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: CmColors.warnBg,
        border: Border.all(color: CmColors.warnBorder),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, size: 15, color: CmColors.warnText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message,
                style: const TextStyle(fontSize: 12.5, color: CmColors.warnText)),
          ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final WorkCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${category.name}, ${category.phase}, ${category.standard}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            decoration: BoxDecoration(
              color: selected ? CmColors.tealTint : CmColors.surface,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: selected ? CmColors.tealBorder : CmColors.border,
                width: 1.5,
              ),
            ),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(category.phase,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: selected ? CmColors.tealDark : CmColors.faint,
                        )),
                    const SizedBox(height: 4),
                    Text(category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: CmColors.text)),
                    const SizedBox(height: 6),
                    Text('${category.id}\n${category.standard}',
                        style: const TextStyle(
                            fontSize: 11, height: 1.5, color: CmColors.muted)),
                  ],
                ),
                Positioned(
                  top: -2,
                  right: -4,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: selected ? 1 : 0,
                    child: const Icon(Icons.check,
                        size: 17, color: CmColors.tealDark),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── Step 2: Enter Dimensions ─────────────────────────
class _DimensionsStep extends StatelessWidget {
  const _DimensionsStep({
    required this.wide,
    required this.categories,
    required this.ctrlFor,
    required this.valueFor,
    required this.onDropdownChanged,
    required this.onBack,
    required this.onRun,
  });

  final bool wide;
  final List<WorkCategory> categories;
  final TextEditingController Function(String catId, String key) ctrlFor;
  final String? Function(String catId, String key) valueFor;
  final void Function(String catId, String key, String value) onDropdownChanged;
  final VoidCallback onBack;
  final VoidCallback onRun;

  static const _rateReference = [
    ['Cement (OPC 53)', '₹390/bag'],
    ['River Sand', '₹35/cft'],
    ['M-Sand', '₹30/cft'],
    ['20mm Aggregate', '₹34/cft'],
    ['Solid Brick', '₹9/nos'],
    ['Steel Fe500', '₹60/kg'],
    ['Vitrified Tile', '₹55/sqft'],
    ['Oil Paint', '₹210/litre'],
    ['AAC Block', '₹50/nos'],
  ];

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: _cardDecoration(),
        child: Column(
          children: [
            const Text('No categories selected.',
                style: TextStyle(color: CmColors.muted)),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onBack, child: const Text('< Back')),
          ],
        ),
      );
    }

    final forms = Column(
      children: [
        for (final cat in categories)
          _CategoryFormCard(
            category: cat,
            config: configFor(cat.id),
            ctrlFor: ctrlFor,
            valueFor: valueFor,
            onDropdownChanged: onDropdownChanged,
          ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Row(
            children: [
              OutlinedButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back, size: 16),
                label: const Text('Back'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: CmColors.text,
                  side: const BorderSide(color: CmColors.border),
                  minimumSize: const Size(0, 42),
                ),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: onRun,
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text('Run Formula Engine'),
                style: FilledButton.styleFrom(
                  backgroundColor: CmColors.teal,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final sidePanels = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Live Preview',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: CmColors.text)),
              SizedBox(height: 24),
              Center(
                child: Text('Enter dimensions to see live subtotals',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: CmColors.faint)),
              ),
              SizedBox(height: 24),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Rate Reference',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: CmColors.text)),
              const SizedBox(height: 10),
              for (final r in _rateReference)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(r[0], style: const TextStyle(fontSize: 12.5, color: CmColors.muted))),
                      Text(r[1], style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: CmColors.text)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 3, child: forms),
          const SizedBox(width: 16),
          SizedBox(width: 260, child: sidePanels),
        ],
      );
    }
    return Column(children: [forms, const SizedBox(height: 16), sidePanels]);
  }
}

class _CategoryFormCard extends StatelessWidget {
  const _CategoryFormCard({
    required this.category,
    required this.config,
    required this.ctrlFor,
    required this.valueFor,
    required this.onDropdownChanged,
  });

  final WorkCategory category;
  final CategoryConfig config;
  final TextEditingController Function(String catId, String key) ctrlFor;
  final String? Function(String catId, String key) valueFor;
  final void Function(String catId, String key, String value) onDropdownChanged;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    final fields = config.fields;
    var i = 0;
    while (i < fields.length) {
      final a = fields[i];
      if (a.wide) {
        rows.add(Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _fieldWidget(a),
        ));
        i += 1;
        continue;
      }
      final b = (i + 1 < fields.length && !fields[i + 1].wide) ? fields[i + 1] : null;
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _fieldWidget(a)),
            const SizedBox(width: 16),
            Expanded(child: b != null ? _fieldWidget(b) : const SizedBox()),
          ],
        ),
      ));
      i += b != null ? 2 : 1;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: CmColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: CmColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            color: CmColors.navy,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Icon(Icons.architecture, size: 15, color: Colors.white.withOpacity(0.9)),
                const SizedBox(width: 8),
                Text(category.name,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13.5)),
                const Spacer(),
                Text(category.standard,
                    style: const TextStyle(color: Color(0xFFBFD0EE), fontSize: 11)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: rows),
          ),
        ],
      ),
    );
  }

  Widget _fieldWidget(DimensionField field) {
    final current = valueFor(category.id, field.key);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(field.label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: CmColors.text)),
        const SizedBox(height: 6),
        if (field.isDropdown)
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              border: Border.all(color: CmColors.border),
              borderRadius: BorderRadius.circular(7),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                isDense: true,
                value: current ?? field.options!.first,
                style: const TextStyle(fontSize: 12.5, color: CmColors.text),
                items: [
                  for (final o in field.options!) DropdownMenuItem(value: o, child: Text(o, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => v == null ? null : onDropdownChanged(category.id, field.key, v),
              ),
            ),
          )
        else
          SizedBox(
            height: 40,
            child: TextField(
              controller: ctrlFor(category.id, field.key),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 12.5),
              decoration: InputDecoration(
                isDense: true,
                hintText: field.hint,
                hintStyle: const TextStyle(fontSize: 12, color: CmColors.faint),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(7),
                  borderSide: const BorderSide(color: CmColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(7),
                  borderSide: const BorderSide(color: CmColors.border),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ───────────────────────── Step 4: Cost & BOQ Viewer ─────────────────────────
class _BoqViewerStep extends StatelessWidget {
  const _BoqViewerStep({
    required this.wide,
    required this.result,
    required this.boqCode,
    required this.version,
    required this.areaSqft,
    required this.onEditInputs,
    required this.onSendForApproval,
  });

  final bool wide;
  final BoqResult result;
  final String boqCode;
  final String version;
  final double areaSqft;
  final VoidCallback onEditInputs;
  final VoidCallback onSendForApproval;

  @override
  Widget build(BuildContext context) {
    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final w in result.warnings) _WarningBanner(w),
        for (final section in result.sections) _MaterialSectionCard(section: section),
        if (result.labourRows.isNotEmpty)
          _LabourTableCard(rows: result.labourRows, total: result.labourTotal),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Row(
            children: [
              OutlinedButton.icon(
                onPressed: onEditInputs,
                icon: const Icon(Icons.arrow_back, size: 16),
                label: const Text('Edit Inputs'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: CmColors.text,
                  side: const BorderSide(color: CmColors.border),
                  minimumSize: const Size(0, 42),
                ),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: onSendForApproval,
                icon: const Icon(Icons.send_rounded, size: 16),
                label: const Text('Send for Approval'),
                style: FilledButton.styleFrom(
                  backgroundColor: CmColors.teal,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: CmColors.navyDeep,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('TOTAL CONSTRUCTION COST',
                  style: TextStyle(color: Color(0xFFBFD0EE), fontSize: 11, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(inr(result.grandTotal),
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('$boqCode · $version · Draft',
                  style: const TextStyle(color: Color(0xFF8EA6D3), fontSize: 11)),
              const SizedBox(height: 14),
              Row(
                children: [
                  _statChip('BOQ Cost', inr(result.materialTotal)),
                  const SizedBox(width: 8),
                  _statChip('Labour', inr(result.labourTotal)),
                  const SizedBox(width: 8),
                  _statChip('Per Sqft',
                      areaSqft > 0 ? inr(result.grandTotal / areaSqft) : '₹0'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('BOQ Material Breakdown',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: CmColors.text)),
              const SizedBox(height: 10),
              for (final s in result.sections)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(child: Text(s.title, style: const TextStyle(fontSize: 12, color: CmColors.text))),
                      Text(inr(s.subtotal), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 8),
                      Text(
                        result.materialTotal > 0
                            ? '${(s.subtotal / result.materialTotal * 100).toStringAsFixed(0)}%'
                            : '0%',
                        style: const TextStyle(fontSize: 11, color: CmColors.muted),
                      ),
                    ],
                  ),
                ),
              const Divider(height: 20, color: CmColors.border),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                decoration: BoxDecoration(color: CmColors.navy, borderRadius: BorderRadius.circular(6)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total BOQ Cost', style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
                    Text(inr(result.materialTotal), style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );

    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 3, child: left),
          const SizedBox(width: 16),
          SizedBox(width: 280, child: right),
        ],
      );
    }
    return Column(children: [left, const SizedBox(height: 16), right]);
  }

  Widget _statChip(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(color: const Color(0x1FFFFFFF), borderRadius: BorderRadius.circular(7)),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: Color(0xFF8EA6D3), fontSize: 10)),
          ],
        ),
      ),
    );
  }
}

class _MaterialSectionCard extends StatelessWidget {
  const _MaterialSectionCard({required this.section});
  final BoqSectionResult section;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: _cardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(section.title,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: CmColors.text)),
                ),
                Text(inr(section.subtotal),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: CmColors.text)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: Text('${section.lines.length} material line items',
                style: const TextStyle(fontSize: 11, color: CmColors.muted)),
          ),
          _FitTable(
            subtitleHeader: 'IS CODE',
            rows: [
              for (final l in section.lines)
                _FitRow(
                  title: l.description,
                  subtitle: l.isCode,
                  unit: l.unit,
                  qty: l.qty,
                  rate: l.rate,
                  amount: l.amount,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LabourTableCard extends StatelessWidget {
  const _LabourTableCard({required this.rows, required this.total});
  final List<LabourRowResult> rows;
  final double total;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: _cardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Labour Requirement & Labour Cost',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: CmColors.text)),
                ),
                Text('${rows.length} labour items', style: const TextStyle(fontSize: 11, color: CmColors.muted)),
              ],
            ),
          ),
          _FitTable(
            subtitleHeader: 'CATEGORY',
            subtitleIsCode: false,
            rows: [
              for (final r in rows)
                _FitRow(
                  title: r.description,
                  subtitle: r.categoryName,
                  unit: r.unit,
                  qty: r.qty,
                  rate: r.rate,
                  amount: r.amount,
                ),
            ],
          ),
          Container(
            width: double.infinity,
            color: CmColors.tealTint,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total Labour Cost',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: CmColors.tealDark)),
                Text(inr(total), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: CmColors.tealDark)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FitRow {
  const _FitRow({
    required this.title,
    required this.subtitle,
    required this.unit,
    required this.qty,
    required this.rate,
    required this.amount,
  });
  final String title;
  final String subtitle; // IS code (materials) or category (labour)
  final String unit;
  final double qty;
  final double rate;
  final double amount;
}

/// Table that always fits the screen width — no horizontal scroll.
/// Wide: real Table with flexible columns. Narrow: stacked rows.
class _FitTable extends StatelessWidget {
  const _FitTable({
    required this.subtitleHeader,
    required this.rows,
    this.subtitleIsCode = true,
  });

  final String subtitleHeader;
  final List<_FitRow> rows;
  final bool subtitleIsCode;

  static const _head = TextStyle(
      fontSize: 10.5, fontWeight: FontWeight.w600, color: CmColors.muted);
  static const _cell = TextStyle(fontSize: 12, color: CmColors.text);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => c.maxWidth >= 640 ? _wide() : _narrow(),
    );
  }

  Widget _wide() {
    Widget h(String t, {bool right = false}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: Text(t,
          textAlign: right ? TextAlign.right : TextAlign.left,
          style: _head),
    );
    Widget d(String t, {bool right = false, TextStyle style = _cell}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
      child: Text(t,
          textAlign: right ? TextAlign.right : TextAlign.left,
          style: style),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Table(
        columnWidths: const {
          0: FixedColumnWidth(32),
          1: FlexColumnWidth(3.2),
          2: FlexColumnWidth(2),
          3: FixedColumnWidth(52),
          4: FlexColumnWidth(1.1),
          5: FlexColumnWidth(1.1),
          6: FlexColumnWidth(1.5),
        },
        border: const TableBorder(
          horizontalInside: BorderSide(color: CmColors.border),
        ),
        children: [
          TableRow(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: CmColors.border)),
            ),
            children: [
              h('NO.'),
              h('DESCRIPTION'),
              h(subtitleHeader),
              h('UNIT'),
              h('QTY', right: true),
              h('RATE (₹)', right: true),
              h('AMOUNT (₹)', right: true),
            ],
          ),
          for (var i = 0; i < rows.length; i++)
            TableRow(children: [
              d('${i + 1}'),
              d(rows[i].title),
              d(rows[i].subtitle,
                  style: TextStyle(
                      fontSize: 11,
                      color: subtitleIsCode ? CmColors.teal : CmColors.text)),
              d(rows[i].unit),
              d(fmtQty(rows[i].qty), right: true),
              d(fmtQty(rows[i].rate), right: true),
              d(inr(rows[i].amount), right: true),
            ]),
        ],
      ),
    );
  }

  Widget _narrow() {
    return Column(
      children: [
        const Divider(height: 1, color: CmColors.border),
        for (var i = 0; i < rows.length; i++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${i + 1}. ',
                        style: _cell.copyWith(
                            fontWeight: FontWeight.w600, color: CmColors.muted)),
                    Expanded(
                      child: Text(rows[i].title,
                          style: _cell.copyWith(fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 8),
                    Text(inr(rows[i].amount),
                        style: _cell.copyWith(fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 3),
                Text(rows[i].subtitle,
                    style: TextStyle(
                        fontSize: 11,
                        color: subtitleIsCode ? CmColors.teal : CmColors.muted)),
                const SizedBox(height: 3),
                Text(
                  'Qty ${fmtQty(rows[i].qty)} ${rows[i].unit}'
                      '  ×  ₹${fmtQty(rows[i].rate)}',
                  style: const TextStyle(fontSize: 11.5, color: CmColors.muted),
                ),
              ],
            ),
          ),
          if (i != rows.length - 1)
            const Divider(height: 1, color: CmColors.border),
        ],
      ],
    );
  }
}

// ───────────────────────── Step 5: Approve ─────────────────────────
class _ApproveStep extends StatelessWidget {
  const _ApproveStep({
    required this.result,
    required this.boqCode,
    required this.version,
    required this.categoriesCount,
    required this.approver,
    required this.approvers,
    required this.onApproverChanged,
    required this.notesController,
    required this.onApprove,
  });

  final BoqResult result;
  final String boqCode;
  final String version;
  final int categoriesCount;
  final String approver;
  final List<String> approvers;
  final ValueChanged<String> onApproverChanged;
  final TextEditingController notesController;
  final VoidCallback onApprove;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateStr = '${now.day} ${_month(now.month)} ${now.year}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.fact_check_outlined, size: 18, color: CmColors.teal),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Cost & BOQ Approval',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: CmColors.text)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: CmColors.bg, borderRadius: BorderRadius.circular(99), border: Border.all(color: CmColors.border)),
                child: const Text('Draft', style: TextStyle(fontSize: 11, color: CmColors.muted)),
              ),
            ],
          ),
          const SizedBox(height: 18),
          LayoutBuilder(builder: (context, c) {
            final wide = c.maxWidth >= 700;
            final summary = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('COST & BOQ SUMMARY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: CmColors.muted)),
                const SizedBox(height: 10),
                _summaryRow('BOQ Code', boqCode),
                _summaryRow('Version', version),
                _summaryRow('BOQ / Material Cost', inr(result.materialTotal)),
                _summaryRow('Labour Cost', inr(result.labourTotal)),
                _summaryRow('Total Construction Cost', inr(result.grandTotal)),
                _summaryRow('Categories', '$categoriesCount sections'),
                _summaryRow('Generated', dateStr),
              ],
            );
            final approval = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('APPROVAL DETAILS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: CmColors.muted)),
                const SizedBox(height: 10),
                const Text('Approved By', style: TextStyle(fontSize: 12, color: CmColors.text)),
                const SizedBox(height: 6),
                Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(border: Border.all(color: CmColors.border), borderRadius: BorderRadius.circular(7)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      isDense: true,
                      value: approver,
                      items: [for (final a in approvers) DropdownMenuItem(value: a, child: Text(a))],
                      onChanged: (v) => v == null ? null : onApproverChanged(v),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Approval Notes', style: TextStyle(fontSize: 12, color: CmColors.text)),
                const SizedBox(height: 6),
                TextField(
                  minLines: 3,
                  maxLines: 4,
                  controller: notesController,
                  decoration: InputDecoration(
                    hintText: 'Any conditions, revisions, or notes...',
                    hintStyle: const TextStyle(fontSize: 12, color: CmColors.faint),
                    contentPadding: const EdgeInsets.all(10),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(7), borderSide: const BorderSide(color: CmColors.border)),
                  ),
                ),
                const SizedBox(height: 12),
                const _InfoBanner('Once approved, this BOQ becomes immutable. A new version must be created for any changes.'),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onApprove,
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: const Text('Approve BOQ'),
                    style: FilledButton.styleFrom(
                      backgroundColor: CmColors.teal,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            );

            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: summary),
                  const SizedBox(width: 32),
                  Expanded(child: approval),
                ],
              );
            }
            return Column(children: [summary, const SizedBox(height: 20), approval]);
          }),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12.5, color: CmColors.muted)),
          Text(value, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: CmColors.text)),
        ],
      ),
    );
  }

  String _month(int m) => const [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ][m - 1];
}

// ───────────────────────── Step 6: Export ─────────────────────────
class _ExportStep extends StatelessWidget {
  const _ExportStep({
    required this.approved,
    required this.approvedBy,
    required this.approvedAt,
    required this.project,
    required this.boqCode,
    required this.version,
    required this.versionHistory,
    required this.onDownload,
    this.exporting = false,
  });

  final bool approved;
  final String approvedBy;
  final DateTime? approvedAt;
  final String project;
  final String boqCode;
  final String version;
  final List<_VersionEntry> versionHistory;
  final ValueChanged<String> onDownload;
  final bool exporting;

  @override
  Widget build(BuildContext context) {
    final filenameBase = '${boqCode}_${project.split(' ').last}_${_dateStamp(DateTime.now())}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (approved)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: CmColors.bg, border: Border.all(color: CmColors.border), borderRadius: BorderRadius.circular(8)),
            child: Row(
              children: [
                const Icon(Icons.check_circle, size: 18, color: CmColors.green),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('BOQ Approved & Locked', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: CmColors.text)),
                      Text(
                        'Approved by $approvedBy · ${_dateTimeStr(approvedAt)} · Immutable',
                        style: const TextStyle(fontSize: 11.5, color: CmColors.muted),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: CmColors.tealTint, borderRadius: BorderRadius.circular(99)),
                  child: const Text('✓ Approved', style: TextStyle(fontSize: 11, color: CmColors.tealDark, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        LayoutBuilder(builder: (context, c) {
          final wide = c.maxWidth >= 700;
          final pdf = _ExportCard(
            icon: Icons.picture_as_pdf_outlined,
            title: 'PDF Report',
            bullets: const [
              'Cover page with project details & company logo',
              'Category-wise subtotals summary',
              'Line-item breakdown with IS code references',
              'Wastage % noted per item',
              'Material rates used (at time of generation)',
              'Liability disclaimer footer',
            ],
            filename: '$filenameBase.pdf',
            buttonLabel: 'Download PDF',
            onDownload: exporting ? null : () => onDownload('PDF'),
          );
          final excel = _ExportCard(
            icon: Icons.table_chart_outlined,
            title: 'Excel Report',
            bullets: const [
              'Sheet 1 — Summary with total cost breakdown',
              'One sheet per category with full line items',
              'Rates sheet — editable material rates used',
              'Auto-SUM formulas on quantity & amount cols',
              'Conditional formatting for budget thresholds',
            ],
            filename: '$filenameBase.xlsx',
            buttonLabel: 'Download Excel',
            onDownload: exporting ? null : () => onDownload('Excel'),
          );
          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: pdf),
                const SizedBox(width: 16),
                Expanded(child: excel),
              ],
            );
          }
          return Column(children: [pdf, const SizedBox(height: 16), excel]);
        }),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('BOQ Version History', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: CmColors.text)),
              const SizedBox(height: 12),
              if (versionHistory.isEmpty)
                const Text('No approved versions yet.', style: TextStyle(fontSize: 12, color: CmColors.muted))
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowHeight: 32,
                    columns: const [
                      DataColumn(label: Text('BOQ CODE', style: TextStyle(fontSize: 10.5, color: CmColors.muted))),
                      DataColumn(label: Text('VERSION', style: TextStyle(fontSize: 10.5, color: CmColors.muted))),
                      DataColumn(label: Text('TOTAL', style: TextStyle(fontSize: 10.5, color: CmColors.muted))),
                      DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 10.5, color: CmColors.muted))),
                      DataColumn(label: Text('GENERATED', style: TextStyle(fontSize: 10.5, color: CmColors.muted))),
                    ],
                    rows: [
                      for (final v in versionHistory.reversed)
                        DataRow(cells: [
                          DataCell(Text(v.code, style: const TextStyle(fontSize: 12))),
                          DataCell(Text(v.version, style: const TextStyle(fontSize: 12))),
                          DataCell(Text(inr(v.total), style: const TextStyle(fontSize: 12))),
                          DataCell(Text(v.status, style: const TextStyle(fontSize: 12, color: CmColors.green))),
                          DataCell(Text(_dateStamp(v.generated), style: const TextStyle(fontSize: 12))),
                        ]),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  String _dateStamp(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _dateTimeStr(DateTime? d) {
    if (d == null) return '—';
    final h = d.hour.toString().padLeft(2, '0');
    final m = d.minute.toString().padLeft(2, '0');
    return '${_dateStamp(d)} · $h:$m';
  }
}

class _ExportCard extends StatelessWidget {
  const _ExportCard({
    required this.icon,
    required this.title,
    required this.bullets,
    required this.filename,
    required this.buttonLabel,
    required this.onDownload,
  });

  final IconData icon;
  final String title;
  final List<String> bullets;
  final String filename;
  final String buttonLabel;
  final VoidCallback? onDownload;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 18, color: CmColors.teal),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: CmColors.text)),
          ]),
          const SizedBox(height: 12),
          const Text('Report will include:', style: TextStyle(fontSize: 11.5, color: CmColors.muted)),
          const SizedBox(height: 6),
          for (final b in bullets)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(Icons.check, size: 13, color: CmColors.green),
                  ),
                  const SizedBox(width: 6),
                  Expanded(child: Text(b, style: const TextStyle(fontSize: 12, color: CmColors.text))),
                ],
              ),
            ),
          const SizedBox(height: 14),
          const Text('Filename Preview', style: TextStyle(fontSize: 11, color: CmColors.muted)),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(color: CmColors.bg, borderRadius: BorderRadius.circular(6), border: Border.all(color: CmColors.border)),
            child: Text(filename, style: const TextStyle(fontSize: 11.5, color: CmColors.muted), overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onDownload,
              icon: const Icon(Icons.download, size: 16),
              label: Text(buttonLabel),
              style: FilledButton.styleFrom(
                backgroundColor: CmColors.teal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── Footer (Step 1 only) ─────────────────────────
class _FooterBar extends StatelessWidget {
  const _FooterBar({
    required this.enabled,
    required this.onNext,
    required this.wide,
    this.hint,
  });

  final bool enabled;
  final VoidCallback onNext;
  final bool wide;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: wide ? 24 : 14, vertical: 12),
      decoration: const BoxDecoration(
        color: CmColors.bg,
        border: Border(top: BorderSide(color: CmColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(hint ?? '',
                style: const TextStyle(fontSize: 12, color: CmColors.muted)),
          ),
          FilledButton(
            onPressed: enabled ? onNext : null,
            style: FilledButton.styleFrom(
              backgroundColor: CmColors.teal,
              disabledBackgroundColor: const Color(0xFFB5C4CC),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            child: const Text('Next: Enter Dimensions  →'),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── Shared ─────────────────────────
BoxDecoration _cardDecoration() => BoxDecoration(
  color: CmColors.surface,
  borderRadius: BorderRadius.circular(10),
  border: Border.all(color: CmColors.border),
);