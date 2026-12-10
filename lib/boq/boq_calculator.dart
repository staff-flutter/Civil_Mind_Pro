import 'boq_models.dart';

/// Turns a category's raw dimension inputs into a priced list of line
/// items. Formulas follow standard estimation practice (dry-volume
/// bulking ~1.33 for mortars, 1 cement bag = 0.0347 cum, etc.) and are
/// close to — but not a certified substitute for — an engineer's own
/// IS-code calculation. Material rates are placeholder market rates;
/// wire these to your Rate Master once that's ready.
class BoqCalculator {
  static const double _bagVolumeCum = 0.0347; // 1 bag of cement in cum
  static const double _sqftToSqm = 0.0929;
  static const double _cumToCft = 35.3147;

  static double _num(Map<String, dynamic> v, String key, [double fallback = 0]) {
    final val = v[key];
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val) ?? fallback;
    return fallback;
  }

  static BoqCategoryResult calculate(String categoryId, Map<String, dynamic> v) {
    switch (categoryId) {
      case 'brickwork':
        return _brickwork(v);
      case 'concreteMix':
        return _concreteMix(v);
      case 'plastering':
        return _plastering(v);
      case 'steelRcc':
        return _steelRcc(v);
      case 'flooringTiles':
        return _flooringTiles(v);
      case 'foundationPcc':
        return _foundationPcc(v);
      case 'waterproofing':
        return _waterproofing(v);
      case 'paintPutty':
        return _paintPutty(v);
      case 'rccSlabDetailing':
        return _rccSlabDetailing(v);
      case 'electricalLoad':
        return _electricalLoad(v);
      case 'aacHollowBrick':
        return _aacHollowBrick(v);
      case 'soilEarthwork':
        return _soilEarthwork(v);
      default:
        return BoqCategoryResult(categoryId: categoryId, categoryName: categoryId, isCode: '-', items: const []);
    }
  }

  static BoqCategoryResult _brickwork(Map<String, dynamic> v) {
    final length = _num(v, 'wallLength', 20);
    final height = _num(v, 'wallHeight', 10);
    final thicknessFt = _num(v, 'wallThickness', 0.75);
    final mortarRatio = _num(v, 'mortarRatio', 6);
    final brickRate = _num(v, 'brickType', 9);
    final wastagePct = _num(v, 'wastagePct', 10);

    final volumeCum = (length * height * thicknessFt) / _cumToCft;
    // ~500 bricks per cum for a standard modular brick with mortar joints.
    final bricksBase = volumeCum * 500;
    final bricks = bricksBase * (1 + wastagePct / 100);
    final mortarVolume = volumeCum * 0.30; // ~30% of wall volume is mortar
    final dryMortarVolume = mortarVolume * 1.33;
    final totalParts = mortarRatio + 1;
    final cementVolume = dryMortarVolume / totalParts;
    final cementBags = cementVolume / _bagVolumeCum;
    final sandVolume = dryMortarVolume - cementVolume;
    final sandCft = sandVolume * _cumToCft;
    final labourCum = volumeCum;

    final items = [
      BoqLineItem(description: 'Solid clay bricks (incl. ${wastagePct.toStringAsFixed(0)}% wastage)', unit: 'nos', qty: bricks.roundToDouble(), rate: brickRate, amount: bricks * brickRate, isRef: 'IS 1077'),
      BoqLineItem(description: 'Cement (mortar)', unit: 'bags', qty: double.parse(cementBags.toStringAsFixed(2)), rate: 395, amount: cementBags * 395, isRef: 'IS 2250'),
      BoqLineItem(description: 'Sand (mortar)', unit: 'cft', qty: double.parse(sandCft.toStringAsFixed(2)), rate: 35, amount: sandCft * 35, isRef: 'IS 2116'),
      BoqLineItem(description: 'Brickwork labour', unit: 'cum', qty: double.parse(labourCum.toStringAsFixed(2)), rate: 1800, amount: labourCum * 1800),
    ];
    return BoqCategoryResult(categoryId: 'brickwork', categoryName: 'Brickwork', isCode: 'IS 2212:1991', items: items);
  }

  static BoqCategoryResult _concreteMix(Map<String, dynamic> v) {
    final length = _num(v, 'length', 20);
    final width = _num(v, 'width', 15);
    final thicknessIn = _num(v, 'thickness', 5);
    final cementBagsPerCum = _num(v, 'grade', 8.0);

    final volumeCum = (length * width * (thicknessIn / 12)) / _cumToCft;
    final cementBags = volumeCum * cementBagsPerCum;
    final sandCft = volumeCum * 1.5 * _cumToCft * 0.28; // ~28% of dry volume as sand, converted
    final aggregateCft = volumeCum * 1.5 * _cumToCft * 0.56;
    final labourCum = volumeCum;

    final items = [
      BoqLineItem(description: 'Cement (M20)', unit: 'bags', qty: double.parse(cementBags.toStringAsFixed(2)), rate: 395, amount: cementBags * 395, isRef: 'IS 456:2000'),
      BoqLineItem(description: 'M-sand / river sand', unit: 'cft', qty: double.parse(sandCft.toStringAsFixed(2)), rate: 28, amount: sandCft * 28, isRef: 'IS 383:2016'),
      BoqLineItem(description: '20mm coarse aggregate', unit: 'cft', qty: double.parse(aggregateCft.toStringAsFixed(2)), rate: 32, amount: aggregateCft * 32, isRef: 'IS 383:2016'),
      BoqLineItem(description: 'Concrete labour & plant', unit: 'cum', qty: double.parse(labourCum.toStringAsFixed(2)), rate: 2200, amount: labourCum * 2200),
    ];
    return BoqCategoryResult(categoryId: 'concreteMix', categoryName: 'Concrete mix', isCode: 'IS 456:2000', items: items);
  }

  static BoqCategoryResult _plastering(Map<String, dynamic> v) {
    final areaSqft = _num(v, 'wallArea', 600);
    final thicknessM = _num(v, 'thickness', 0.012);
    final mortarRatio = _num(v, 'mortarRatio', 4);

    final areaSqm = areaSqft * _sqftToSqm;
    final wetVolume = areaSqm * thicknessM;
    final dryVolume = wetVolume * 1.30;
    final totalParts = mortarRatio + 1;
    final cementVolume = dryVolume / totalParts;
    final cementBags = cementVolume / _bagVolumeCum;
    final sandCft = (dryVolume - cementVolume) * _cumToCft;
    final labourAmount = areaSqft * 18;

    final items = [
      BoqLineItem(description: 'Cement (1:${mortarRatio.toStringAsFixed(0)} mortar, ${(thicknessM * 1000).toStringAsFixed(0)}mm)', unit: 'bags', qty: double.parse(cementBags.toStringAsFixed(2)), rate: 395, amount: cementBags * 395, isRef: 'IS 1661:1972'),
      BoqLineItem(description: 'River sand', unit: 'cft', qty: double.parse(sandCft.toStringAsFixed(2)), rate: 35, amount: sandCft * 35, isRef: 'IS 2116'),
      BoqLineItem(description: 'Plastering labour', unit: 'sqft', qty: areaSqft, rate: 18, amount: labourAmount),
    ];
    return BoqCategoryResult(categoryId: 'plastering', categoryName: 'Plastering', isCode: 'IS 1661:1972', items: items);
  }

  static BoqCategoryResult _steelRcc(Map<String, dynamic> v) {
    final area = _num(v, 'builtUpArea', 1000);
    final kgPerSqft = _num(v, 'buildingType', 4.5);

    final steelKg = area * kgPerSqft;
    final bindingWireKg = steelKg * 0.009; // ~0.9% of steel weight
    final fabricationMt = steelKg / 1000;

    final items = [
      BoqLineItem(description: 'TMT Fe500 steel (${kgPerSqft.toStringAsFixed(1)} kg/sqft)', unit: 'kg', qty: steelKg.roundToDouble(), rate: 60, amount: steelKg * 60, isRef: 'IS 456:2000'),
      BoqLineItem(description: 'Binding wire', unit: 'kg', qty: double.parse(bindingWireKg.toStringAsFixed(1)), rate: 80, amount: bindingWireKg * 80),
      BoqLineItem(description: 'Steel fabrication labour', unit: 'MT', qty: double.parse(fabricationMt.toStringAsFixed(1)), rate: 8500, amount: fabricationMt * 8500),
    ];
    return BoqCategoryResult(categoryId: 'steelRcc', categoryName: 'Steel / RCC', isCode: 'IS 456:2000', items: items);
  }

  static BoqCategoryResult _flooringTiles(Map<String, dynamic> v) {
    final area = _num(v, 'floorArea', 800);
    final tileRate = _num(v, 'tileType', 198);
    final tileSizeSqm = _num(v, 'tileSize', 0.36);

    final areaSqm = area * _sqftToSqm;
    final tilesBase = areaSqm / tileSizeSqm;
    final tiles = tilesBase * 1.10; // 10% wastage
    final cementBags = area * 0.026;
    final adhesiveBags = area * 0.0465;
    final labourAmount = area * 22;

    final items = [
      BoqLineItem(description: 'Vitrified tiles (600x600mm, incl. 10% wastage)', unit: 'nos', qty: tiles.roundToDouble(), rate: tileRate, amount: tiles * tileRate),
      BoqLineItem(description: 'Cement for tile bedding', unit: 'bags', qty: double.parse(cementBags.toStringAsFixed(2)), rate: 395, amount: cementBags * 395, isRef: 'IS 1237'),
      BoqLineItem(description: 'Tile adhesive / bedding mortar', unit: 'bag', qty: double.parse(adhesiveBags.toStringAsFixed(2)), rate: 220, amount: adhesiveBags * 220),
      BoqLineItem(description: 'Tile laying labour', unit: 'sqft', qty: area, rate: 22, amount: labourAmount),
    ];
    return BoqCategoryResult(categoryId: 'flooringTiles', categoryName: 'Flooring & tiles', isCode: 'IS 1237', items: items);
  }

  static BoqCategoryResult _foundationPcc(Map<String, dynamic> v) {
    final length = _num(v, 'footingLength', 20);
    final width = _num(v, 'footingWidth', 15);
    final depth = _num(v, 'excavationDepth', 5);

    final excavationCumBase = (length * width * depth) / _cumToCft;
    final excavationCum = excavationCumBase * 1.15; // 15% swell
    final pccCum = (length * width * (75 / 304.8)) / _cumToCft * 5.5; // 75mm PCC under footing, scaled
    final cementBags = pccCum * 3.3;
    final lorryTrips = (excavationCum / 5).ceil();

    final items = [
      BoqLineItem(description: 'Excavation (incl. 15% swell)', unit: 'cum', qty: double.parse(excavationCum.toStringAsFixed(2)), rate: 400, amount: excavationCum * 400, isRef: 'IS 1200'),
      BoqLineItem(description: 'PCC 1:4:8 (75mm under footing)', unit: 'cum', qty: double.parse(pccCum.toStringAsFixed(2)), rate: null, amount: 0, isRef: 'IS 456'),
      BoqLineItem(description: 'Cement for PCC', unit: 'bags', qty: double.parse(cementBags.toStringAsFixed(2)), rate: 395, amount: cementBags * 395, isRef: 'IS 456'),
      BoqLineItem(description: 'Lorry trips (5 cum each)', unit: 'trips', qty: lorryTrips.toDouble(), rate: 1200, amount: lorryTrips * 1200),
    ];
    return BoqCategoryResult(categoryId: 'foundationPcc', categoryName: 'Foundation & PCC', isCode: 'IS 1080:1985', items: items);
  }

  static BoqCategoryResult _waterproofing(Map<String, dynamic> v) {
    final area = _num(v, 'area', 400);
    final rate = _num(v, 'system', 45);
    final items = [
      BoqLineItem(description: 'Waterproofing material & application', unit: 'sqft', qty: area, rate: rate, amount: area * rate, isRef: 'IS 2645:2003'),
      BoqLineItem(description: 'Surface prep & priming labour', unit: 'sqft', qty: area, rate: 8, amount: area * 8),
    ];
    return BoqCategoryResult(categoryId: 'waterproofing', categoryName: 'Waterproofing', isCode: 'IS 2645:2003', items: items);
  }

  static BoqCategoryResult _paintPutty(Map<String, dynamic> v) {
    final area = _num(v, 'area', 900);
    final rate = _num(v, 'finish', 22);
    final items = [
      BoqLineItem(description: 'Putty + paint material & labour', unit: 'sqft', qty: area, rate: rate, amount: area * rate, isRef: 'NBC 2016'),
    ];
    return BoqCategoryResult(categoryId: 'paintPutty', categoryName: 'Paint & putty', isCode: 'NBC 2016', items: items);
  }

  static BoqCategoryResult _rccSlabDetailing(Map<String, dynamic> v) {
    final area = _num(v, 'slabArea', 1000);
    final thicknessIn = _num(v, 'slabThickness', 5);
    final volumeCum = (area * (thicknessIn / 12)) / _cumToCft;
    final steelKg = area * 3.5; // slab reinforcement, lighter than full structure
    final items = [
      BoqLineItem(description: 'Slab reinforcement steel', unit: 'kg', qty: steelKg.roundToDouble(), rate: 60, amount: steelKg * 60, isRef: 'IS 456 Cl.26'),
      BoqLineItem(description: 'Shuttering & de-shuttering labour', unit: 'sqft', qty: area, rate: 35, amount: area * 35),
      BoqLineItem(description: 'Slab concrete volume (reference only)', unit: 'cum', qty: double.parse(volumeCum.toStringAsFixed(2)), rate: null, amount: 0),
    ];
    return BoqCategoryResult(categoryId: 'rccSlabDetailing', categoryName: 'RCC slab detailing', isCode: 'IS 456 Cl.26', items: items);
  }

  static BoqCategoryResult _electricalLoad(Map<String, dynamic> v) {
    final area = _num(v, 'builtUpArea', 1000);
    final wattsPerSqft = _num(v, 'loadClass', 2.0);
    final totalWatts = area * wattsPerSqft;
    final points = (area / 100).ceil() * 6; // rough points-per-100sqft estimate
    final items = [
      BoqLineItem(description: 'Estimated connected load', unit: 'W', qty: totalWatts, rate: null, amount: 0, isRef: 'IS 732:1989'),
      BoqLineItem(description: 'Wiring points (light/plug/switch)', unit: 'nos', qty: points.toDouble(), rate: 650, amount: points * 650),
    ];
    return BoqCategoryResult(categoryId: 'electricalLoad', categoryName: 'Electrical load', isCode: 'IS 732:1989', items: items);
  }

  static BoqCategoryResult _aacHollowBrick(Map<String, dynamic> v) {
    final area = _num(v, 'wallArea', 600);
    final blockRate = _num(v, 'blockSize', 50);
    final wastagePct = _num(v, 'wastagePct', 5);
    // ~0.81 blocks per sqft for a 200mm AAC block wall (600x200x200mm face).
    final blocksBase = area * 0.81;
    final blocks = blocksBase * (1 + wastagePct / 100);
    final cementBags = area * 0.0162;
    final sandCft = area * 0.0792;
    final labourAmount = area * 24;

    final items = [
      BoqLineItem(description: 'AAC 200mm (full wall) (incl. ${wastagePct.toStringAsFixed(0)}% wastage)', unit: 'nos', qty: blocks.roundToDouble(), rate: blockRate, amount: blocks * blockRate, isRef: 'IS 2185 Pt.3'),
      BoqLineItem(description: 'Cement (thin-bed / 1:4 mortar)', unit: 'bags', qty: double.parse(cementBags.toStringAsFixed(2)), rate: 395, amount: cementBags * 395, isRef: 'IS 2250'),
      BoqLineItem(description: 'Sand', unit: 'cft', qty: double.parse(sandCft.toStringAsFixed(2)), rate: 35, amount: sandCft * 35),
      BoqLineItem(description: 'Masonry labour', unit: 'sqft', qty: area, rate: 24, amount: area * 24),
    ];
    return BoqCategoryResult(categoryId: 'aacHollowBrick', categoryName: 'AAC / hollow brick', isCode: 'IS 2185 Pt.3', items: items);
  }

  static BoqCategoryResult _soilEarthwork(Map<String, dynamic> v) {
    final length = _num(v, 'length', 10);
    final width = _num(v, 'width', 8);
    final depth = _num(v, 'depth', 1.5);
    final swell = _num(v, 'soilType', 1.10);

    final inSituCum = length * width * depth;
    final disposalCum = inSituCum * swell;
    final lorryTrips = (disposalCum / 5).ceil();

    final items = [
      BoqLineItem(description: 'Excavation (in-situ volume)', unit: 'cum', qty: double.parse(inSituCum.toStringAsFixed(2)), rate: 350, amount: inSituCum * 350, isRef: 'IS 2720'),
      BoqLineItem(description: 'Disposal (loose, swell x${swell.toStringAsFixed(2)})', unit: 'cum', qty: double.parse(disposalCum.toStringAsFixed(2)), rate: null, amount: 0, isRef: 'IS 1200'),
      BoqLineItem(description: 'Lorry trips (5 cum capacity)', unit: 'trips', qty: lorryTrips.toDouble(), rate: 1200, amount: lorryTrips * 1200),
    ];
    return BoqCategoryResult(categoryId: 'soilEarthwork', categoryName: 'Soil & earthwork', isCode: 'IS 2720', items: items);
  }
}
