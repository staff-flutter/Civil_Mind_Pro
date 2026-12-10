import '../models/models.dart';
import '../models/rate_models.dart' hide MaterialRate;

/// The 19 categories referenced in the architecture diagram
/// (services/formulas/ — brickwork, concrete, rccSlab, + 16 more),
/// grouped the way a site engineer would group a BOQ.
const List<BoqCategoryDef> boqCategories = [
  BoqCategoryDef(
    key: 'excavation',
    label: 'Earthwork Excavation',
    moduleGroup: 'Substructure',
    fields: [
      DimensionField('length', 'Length', 'm'),
      DimensionField('width', 'Width', 'm'),
      DimensionField('depth', 'Depth', 'm'),
    ],
  ),
  BoqCategoryDef(
    key: 'pcc',
    label: 'PCC — Plain Cement Concrete',
    moduleGroup: 'Substructure',
    fields: [
      DimensionField('length', 'Length', 'm'),
      DimensionField('width', 'Width', 'm'),
      DimensionField('thickness', 'Thickness', 'mm'),
    ],
  ),
  BoqCategoryDef(
    key: 'rccFooting',
    label: 'RCC Footing',
    moduleGroup: 'Substructure',
    fields: [
      DimensionField('count', 'No. of footings', 'nos'),
      DimensionField('length', 'Length', 'm'),
      DimensionField('width', 'Width', 'm'),
      DimensionField('depth', 'Depth', 'm'),
    ],
  ),
  BoqCategoryDef(
    key: 'rccColumn',
    label: 'RCC Column',
    moduleGroup: 'Superstructure',
    fields: [
      DimensionField('count', 'No. of columns', 'nos'),
      DimensionField('width', 'Width', 'mm'),
      DimensionField('depth', 'Depth', 'mm'),
      DimensionField('height', 'Height', 'm'),
    ],
  ),
  BoqCategoryDef(
    key: 'rccBeam',
    label: 'RCC Beam',
    moduleGroup: 'Superstructure',
    fields: [
      DimensionField('count', 'No. of beams', 'nos'),
      DimensionField('length', 'Length', 'm'),
      DimensionField('width', 'Width', 'mm'),
      DimensionField('depth', 'Depth', 'mm'),
    ],
  ),
  BoqCategoryDef(
    key: 'rccSlab',
    label: 'RCC Slab',
    moduleGroup: 'Superstructure',
    fields: [
      DimensionField('length', 'Length', 'm'),
      DimensionField('width', 'Width', 'm'),
      DimensionField('thickness', 'Thickness', 'mm'),
    ],
  ),
  BoqCategoryDef(
    key: 'brickwork',
    label: 'Brickwork',
    moduleGroup: 'Superstructure',
    fields: [
      DimensionField('length', 'Length', 'm'),
      DimensionField('height', 'Height', 'm'),
      DimensionField('thickness', 'Thickness', 'mm'),
    ],
  ),
  BoqCategoryDef(
    key: 'steel',
    label: 'Steel Reinforcement',
    moduleGroup: 'Superstructure',
    fields: [
      DimensionField('area', 'Built-up area', 'sqft'),
      DimensionField('rateKgPerSqft', 'Steel rate', 'kg/sqft'),
    ],
  ),
  BoqCategoryDef(
    key: 'shuttering',
    label: 'Shuttering / Formwork',
    moduleGroup: 'Superstructure',
    fields: [
      DimensionField('area', 'Contact area', 'sqm'),
    ],
  ),
  BoqCategoryDef(
    key: 'plastering',
    label: 'Plastering',
    moduleGroup: 'Finishes',
    fields: [
      DimensionField('area', 'Area', 'sqm'),
      DimensionField('coats', 'No. of coats', 'nos'),
    ],
  ),
  BoqCategoryDef(
    key: 'flooring',
    label: 'Flooring & Tiling',
    moduleGroup: 'Finishes',
    fields: [
      DimensionField('area', 'Area', 'sqft'),
    ],
  ),
  BoqCategoryDef(
    key: 'waterproofing',
    label: 'Waterproofing',
    moduleGroup: 'Finishes',
    fields: [
      DimensionField('area', 'Area', 'sqm'),
      DimensionField('layers', 'No. of layers', 'nos'),
    ],
  ),
  BoqCategoryDef(
    key: 'doorsWindows',
    label: 'Doors & Windows',
    moduleGroup: 'Finishes',
    fields: [
      DimensionField('count', 'No. of openings', 'nos'),
      DimensionField('width', 'Avg width', 'm'),
      DimensionField('height', 'Avg height', 'm'),
    ],
  ),
  BoqCategoryDef(
    key: 'painting',
    label: 'Painting',
    moduleGroup: 'Finishes',
    fields: [
      DimensionField('area', 'Area', 'sqm'),
      DimensionField('coats', 'No. of coats', 'nos'),
    ],
  ),
  BoqCategoryDef(
    key: 'falseCeiling',
    label: 'False Ceiling',
    moduleGroup: 'Finishes',
    fields: [
      DimensionField('area', 'Area', 'sqft'),
    ],
  ),
  BoqCategoryDef(
    key: 'roofing',
    label: 'Roofing / Terrace Treatment',
    moduleGroup: 'Finishes',
    fields: [
      DimensionField('area', 'Area', 'sqm'),
    ],
  ),
  BoqCategoryDef(
    key: 'compoundWall',
    label: 'Compound Wall',
    moduleGroup: 'Superstructure',
    fields: [
      DimensionField('length', 'Length', 'm'),
      DimensionField('height', 'Height', 'm'),
      DimensionField('thickness', 'Thickness', 'mm'),
    ],
  ),
  BoqCategoryDef(
    key: 'electrical',
    label: 'Electrical Wiring',
    moduleGroup: 'MEP',
    fields: [
      DimensionField('points', 'No. of points', 'nos'),
      DimensionField('area', 'Built-up area', 'sqft'),
    ],
  ),
  BoqCategoryDef(
    key: 'plumbing',
    label: 'Plumbing & Sanitary',
    moduleGroup: 'MEP',
    fields: [
      DimensionField('points', 'No. of points', 'nos'),
      DimensionField('floors', 'No. of floors', 'nos'),
    ],
  ),
];

final List<Project> mockProjects = [
  Project(
    id: 'p1',
    projectCode: 'CMP-2026-014',
    clientName: 'Reddy Residences',
    siteAddress: 'Kondapur, Hyderabad',
    builtUpAreaSqft: 3200,
    floors: 3,
    projectType: ProjectType.residential,
    status: ProjectStatus.inProgress,
    createdAt: DateTime(2026, 8, 12),
  ),
  Project(
    id: 'p2',
    projectCode: 'CMP-2026-011',
    clientName: 'Vertex Business Park',
    siteAddress: 'Gachibowli, Hyderabad',
    builtUpAreaSqft: 48000,
    floors: 6,
    projectType: ProjectType.commercial,
    status: ProjectStatus.draft,
    createdAt: DateTime(2026, 8, 2),
  ),
  Project(
    id: 'p3',
    projectCode: 'CMP-2026-009',
    clientName: 'Sri Sai Warehousing',
    siteAddress: 'Patancheru, Hyderabad',
    builtUpAreaSqft: 22000,
    floors: 1,
    projectType: ProjectType.industrial,
    status: ProjectStatus.completed,
    createdAt: DateTime(2026, 7, 18),
  ),
  Project(
    id: 'p4',
    projectCode: 'CMP-2026-016',
    clientName: 'Nalanda Public School',
    siteAddress: 'Miyapur, Hyderabad',
    builtUpAreaSqft: 15500,
    floors: 2,
    projectType: ProjectType.institutional,
    status: ProjectStatus.inProgress,
    createdAt: DateTime(2026, 8, 20),
  ),
];

final List<MaterialRate> mockMaterialRates = [
  MaterialRate(
    materialCode: 'MAT-001',
    materialName: 'Cement (OPC 53 Grade)',
    unit: 'bag (50kg)',
    rateINR: 412,
    lastUpdated: DateTime(2026, 8, 25),
    source: 'District schedule of rates',
  ),
  MaterialRate(
    materialCode: 'MAT-002',
    materialName: 'TMT Steel Fe500',
    unit: 'kg',
    rateINR: 68.5,
    lastUpdated: DateTime(2026, 8, 25),
    source: 'Vendor quote — Jindal',
  ),
  MaterialRate(
    materialCode: 'MAT-003',
    materialName: 'River Sand',
    unit: 'cft',
    rateINR: 58,
    lastUpdated: DateTime(2026, 8, 18),
    source: 'Local supplier',
  ),
  MaterialRate(
    materialCode: 'MAT-004',
    materialName: 'Red Clay Brick (Class A)',
    unit: 'nos',
    rateINR: 8.2,
    lastUpdated: DateTime(2026, 8, 18),
    source: 'Local supplier',
  ),
  MaterialRate(
    materialCode: 'MAT-005',
    materialName: '20mm Aggregate',
    unit: 'cft',
    rateINR: 46,
    lastUpdated: DateTime(2026, 8, 18),
    source: 'Local supplier',
  ),
  MaterialRate(
    materialCode: 'MAT-006',
    materialName: 'Vitrified Tile 2x2',
    unit: 'sqft',
    rateINR: 62,
    lastUpdated: DateTime(2026, 8, 10),
    source: 'Vendor quote — Kajaria',
  ),
  MaterialRate(
    materialCode: 'MAT-007',
    materialName: 'Exterior Emulsion Paint',
    unit: 'litre',
    rateINR: 285,
    lastUpdated: DateTime(2026, 8, 5),
    source: 'Vendor quote — Asian Paints',
  ),
  MaterialRate(
    materialCode: 'MAT-008',
    materialName: 'UPVC Window (per sqft)',
    unit: 'sqft',
    rateINR: 410,
    lastUpdated: DateTime(2026, 7, 29),
    source: 'Vendor quote — Fenesta',
  ),
];

/// A ready-made draft BOQ, used to populate the Viewer screen when opened
/// directly from the Dashboard rather than through the generator flow.
Boq buildSampleBoq() {
  return Boq(
    id: 'boq1',
    boqCode: 'BOQ-CMP-2026-014-v1',
    version: 1,
    status: BoqStatus.draft,
    generatedAt: DateTime(2026, 8, 30),
    sections: [
      BoqSection(
        category: 'Earthwork Excavation',
        lineItems: [
          LineItem(
            description: 'Excavation in ordinary soil up to 1.5m depth',
            isCodeRef: 'IS 1200-1',
            unit: 'cum',
            quantity: 84.0,
            rateINR: 210,
          ),
        ],
      ),
      BoqSection(
        category: 'RCC Footing',
        lineItems: [
          LineItem(
            description: 'RCC M25 isolated footing incl. reinforcement',
            isCodeRef: 'IS 456:2000',
            unit: 'cum',
            quantity: 18.6,
            rateINR: 9800,
          ),
        ],
        warnings: [
          'Steel percentage assumed at 1.2% — confirm against structural drawing.',
        ],
      ),
      BoqSection(
        category: 'Brickwork',
        lineItems: [
          LineItem(
            description: '230mm brick masonry in CM 1:6',
            isCodeRef: 'IS 2212:1991',
            unit: 'sqm',
            quantity: 512.0,
            rateINR: 780,
          ),
        ],
      ),
      BoqSection(
        category: 'RCC Slab',
        lineItems: [
          LineItem(
            description: '125mm RCC slab M25 incl. shuttering & steel',
            isCodeRef: 'IS 456:2000',
            unit: 'sqm',
            quantity: 940.0,
            rateINR: 2150,
          ),
        ],
      ),
    ],
  );
}
