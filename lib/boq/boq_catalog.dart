import 'boq_models.dart';

/// The full list of BOQ categories, in the order they appear in the
/// "Select calculation categories" grid. Each category carries its
/// own dimension-entry fields, so the wizard UI can render step 2
/// generically instead of needing a hand-built form per category.
class BoqCatalog {
  static const List<BoqCategoryDef> categories = [
    BoqCategoryDef(
      id: 'brickwork',
      name: 'Brickwork',
      isCode: 'IS 2212:1991',
      priority: BoqPriority.p1,
      fields: [
        BoqFieldSpec(key: 'wallLength', label: 'Wall length', unit: 'ft', type: BoqFieldType.number, defaultValue: 20.0),
        BoqFieldSpec(key: 'wallHeight', label: 'Wall height', unit: 'ft', type: BoqFieldType.number, defaultValue: 10.0),
        BoqFieldSpec(
          key: 'wallThickness',
          label: 'Wall thickness',
          type: BoqFieldType.dropdown,
          options: [
            BoqOption('4.5 inch (0.375 ft)', 0.375),
            BoqOption('9 inch (0.75 ft)', 0.75),
            BoqOption('13.5 inch (1.125 ft)', 1.125),
          ],
          defaultValue: 0.75,
        ),
        BoqFieldSpec(
          key: 'mortarRatio',
          label: 'Mortar ratio (1:x)',
          type: BoqFieldType.dropdown,
          options: [
            BoqOption('1:4 (rich)', 4),
            BoqOption('1:6 (standard)', 6),
            BoqOption('1:8 (economy)', 8),
          ],
          defaultValue: 6,
        ),
        BoqFieldSpec(
          key: 'brickType',
          label: 'Brick type',
          type: BoqFieldType.dropdown,
          options: [
            BoqOption('Solid clay brick', 9.0), // ₹/brick base rate
            BoqOption('Fly ash brick', 7.5),
            BoqOption('Wire cut brick', 10.5),
          ],
          defaultValue: 9.0,
        ),
        BoqFieldSpec(key: 'wastagePct', label: 'Wastage', unit: '%', type: BoqFieldType.number, defaultValue: 10.0),
      ],
    ),
    BoqCategoryDef(
      id: 'concreteMix',
      name: 'Concrete mix',
      isCode: 'IS 456:2000',
      priority: BoqPriority.p1,
      fields: [
        BoqFieldSpec(key: 'length', label: 'Length', unit: 'ft', type: BoqFieldType.number, defaultValue: 20.0),
        BoqFieldSpec(key: 'width', label: 'Width', unit: 'ft', type: BoqFieldType.number, defaultValue: 15.0),
        BoqFieldSpec(key: 'thickness', label: 'Thickness / depth', unit: 'inches', type: BoqFieldType.number, defaultValue: 5.0),
        BoqFieldSpec(
          key: 'grade',
          label: 'Concrete grade',
          type: BoqFieldType.dropdown,
          options: [
            BoqOption('M15 (lean mix)', 6.4), // bags of cement per cum
            BoqOption('M20 (residential slabs)', 8.0),
            BoqOption('M25 (heavy duty)', 9.2),
          ],
          defaultValue: 8.0,
        ),
      ],
    ),
    BoqCategoryDef(
      id: 'plastering',
      name: 'Plastering',
      isCode: 'IS 1661:1972',
      priority: BoqPriority.p1,
      fields: [
        BoqFieldSpec(key: 'wallArea', label: 'Wall area', unit: 'sqft', type: BoqFieldType.number, defaultValue: 600.0),
        BoqFieldSpec(
          key: 'thickness',
          label: 'Plaster thickness',
          type: BoqFieldType.dropdown,
          options: [
            BoqOption('12mm (internal)', 0.012),
            BoqOption('15mm (internal, rough)', 0.015),
            BoqOption('20mm (external)', 0.020),
          ],
          defaultValue: 0.012,
        ),
        BoqFieldSpec(
          key: 'mortarRatio',
          label: 'Mortar ratio (1:x)',
          type: BoqFieldType.dropdown,
          options: [
            BoqOption('1:3 (external)', 3),
            BoqOption('1:4 (internal)', 4),
            BoqOption('1:6 (economy)', 6),
          ],
          defaultValue: 4,
        ),
      ],
    ),
    BoqCategoryDef(
      id: 'steelRcc',
      name: 'Steel / RCC',
      isCode: 'IS 456:2000',
      priority: BoqPriority.p1,
      fields: [
        BoqFieldSpec(key: 'builtUpArea', label: 'Built-up area', unit: 'sqft', type: BoqFieldType.number, defaultValue: 1000.0),
        BoqFieldSpec(
          key: 'buildingType',
          label: 'Building type',
          type: BoqFieldType.dropdown,
          options: [
            BoqOption('Residential (4.5 kg/sqft)', 4.5),
            BoqOption('Commercial (5.5 kg/sqft)', 5.5),
            BoqOption('Industrial (6.5 kg/sqft)', 6.5),
          ],
          defaultValue: 4.5,
        ),
      ],
    ),
    BoqCategoryDef(
      id: 'flooringTiles',
      name: 'Flooring & tiles',
      isCode: 'IS 1237',
      priority: BoqPriority.p1,
      fields: [
        BoqFieldSpec(key: 'floorArea', label: 'Floor area', unit: 'sqft', type: BoqFieldType.number, defaultValue: 800.0),
        BoqFieldSpec(
          key: 'tileType',
          label: 'Tile type',
          type: BoqFieldType.dropdown,
          options: [
            BoqOption('Ceramic 300x300mm', 65.0), // ₹/tile
            BoqOption('Vitrified 600x600mm', 198.0),
            BoqOption('Vitrified 800x800mm', 340.0),
          ],
          defaultValue: 198.0,
        ),
        BoqFieldSpec(
          key: 'tileSize',
          label: 'Tile size',
          type: BoqFieldType.dropdown,
          options: [
            BoqOption('300x300 (0.09 sqm)', 0.09),
            BoqOption('600x600 (0.36 sqm)', 0.36),
            BoqOption('800x800 (0.64 sqm)', 0.64),
          ],
          defaultValue: 0.36,
        ),
      ],
    ),
    BoqCategoryDef(
      id: 'foundationPcc',
      name: 'Foundation & PCC',
      isCode: 'IS 1080:1985',
      priority: BoqPriority.p1,
      fields: [
        BoqFieldSpec(key: 'footingLength', label: 'Footing length', unit: 'ft', type: BoqFieldType.number, defaultValue: 20.0),
        BoqFieldSpec(key: 'footingWidth', label: 'Footing width', unit: 'ft', type: BoqFieldType.number, defaultValue: 15.0),
        BoqFieldSpec(key: 'excavationDepth', label: 'Excavation depth', unit: 'ft', type: BoqFieldType.number, defaultValue: 5.0),
      ],
    ),
    BoqCategoryDef(
      id: 'waterproofing',
      name: 'Waterproofing',
      isCode: 'IS 2645:2003',
      priority: BoqPriority.p2,
      fields: [
        BoqFieldSpec(key: 'area', label: 'Area to treat', unit: 'sqft', type: BoqFieldType.number, defaultValue: 400.0),
        BoqFieldSpec(
          key: 'system',
          label: 'Waterproofing system',
          type: BoqFieldType.dropdown,
          options: [
            BoqOption('Brush-applied coating', 45.0), // ₹/sqft
            BoqOption('APP membrane', 85.0),
            BoqOption('Crystalline slurry', 60.0),
          ],
          defaultValue: 45.0,
        ),
      ],
    ),
    BoqCategoryDef(
      id: 'paintPutty',
      name: 'Paint & putty',
      isCode: 'NBC 2016',
      priority: BoqPriority.p2,
      fields: [
        BoqFieldSpec(key: 'area', label: 'Wall area', unit: 'sqft', type: BoqFieldType.number, defaultValue: 900.0),
        BoqFieldSpec(
          key: 'finish',
          label: 'Finish',
          type: BoqFieldType.dropdown,
          options: [
            BoqOption('Putty + 2 coats emulsion', 22.0), // ₹/sqft
            BoqOption('Putty + premium emulsion', 32.0),
            BoqOption('Exterior weatherproof paint', 38.0),
          ],
          defaultValue: 22.0,
        ),
      ],
    ),
    BoqCategoryDef(
      id: 'rccSlabDetailing',
      name: 'RCC slab detailing',
      isCode: 'IS 456 Cl.26',
      priority: BoqPriority.p2,
      fields: [
        BoqFieldSpec(key: 'slabArea', label: 'Slab area', unit: 'sqft', type: BoqFieldType.number, defaultValue: 1000.0),
        BoqFieldSpec(key: 'slabThickness', label: 'Slab thickness', unit: 'inches', type: BoqFieldType.number, defaultValue: 5.0),
      ],
    ),
    BoqCategoryDef(
      id: 'electricalLoad',
      name: 'Electrical load',
      isCode: 'IS 732:1989',
      priority: BoqPriority.p2,
      fields: [
        BoqFieldSpec(key: 'builtUpArea', label: 'Built-up area', unit: 'sqft', type: BoqFieldType.number, defaultValue: 1000.0),
        BoqFieldSpec(
          key: 'loadClass',
          label: 'Load class',
          type: BoqFieldType.dropdown,
          options: [
            BoqOption('Residential (2 W/sqft)', 2.0),
            BoqOption('Commercial (4 W/sqft)', 4.0),
          ],
          defaultValue: 2.0,
        ),
      ],
    ),
    BoqCategoryDef(
      id: 'aacHollowBrick',
      name: 'AAC / hollow brick',
      isCode: 'IS 2185 Pt.3',
      priority: BoqPriority.p2,
      fields: [
        BoqFieldSpec(key: 'wallArea', label: 'Wall area', unit: 'sqft', type: BoqFieldType.number, defaultValue: 600.0),
        BoqFieldSpec(
          key: 'blockSize',
          label: 'Block type',
          type: BoqFieldType.dropdown,
          options: [
            BoqOption('AAC 100mm (partition wall)', 30.0), // ₹/block
            BoqOption('AAC 200mm (full wall)', 50.0),
          ],
          defaultValue: 50.0,
        ),
        BoqFieldSpec(key: 'wastagePct', label: 'Wastage', unit: '%', type: BoqFieldType.number, defaultValue: 5.0),
      ],
    ),
    BoqCategoryDef(
      id: 'soilEarthwork',
      name: 'Soil & earthwork',
      isCode: 'IS 2720',
      priority: BoqPriority.p2,
      fields: [
        BoqFieldSpec(key: 'length', label: 'Length', unit: 'm', type: BoqFieldType.number, defaultValue: 10.0),
        BoqFieldSpec(key: 'width', label: 'Width', unit: 'm', type: BoqFieldType.number, defaultValue: 8.0),
        BoqFieldSpec(key: 'depth', label: 'Depth', unit: 'm', type: BoqFieldType.number, defaultValue: 1.5),
        BoqFieldSpec(
          key: 'soilType',
          label: 'Soil type',
          type: BoqFieldType.dropdown,
          options: [
            BoqOption('Sandy / red soil (swell x1.10)', 1.10),
            BoqOption('Black cotton soil (swell x1.20)', 1.20),
            BoqOption('Rocky (swell x1.50)', 1.50),
          ],
          defaultValue: 1.10,
        ),
      ],
    ),
  ];

  static BoqCategoryDef byId(String id) => categories.firstWhere((c) => c.id == id);
}
