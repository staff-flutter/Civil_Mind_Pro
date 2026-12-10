// ─────────────────────────────────────────────────────────────────────────
// MERGE NOTES
// ─────────────────────────────────────────────────────────────────────────
// This replaces/extends the `MaterialRate` class you already have in
// models/models.dart. I don't have your original file, so:
//   • If `MaterialRate` doesn't exist elsewhere, just drop this whole file
//     in as `lib/models/models.dart` (or import it alongside).
//   • If it DOES exist elsewhere with the same name, merge these fields in
//     (materialCode, materialName, unit, rateINR, lastUpdated, source were
//     your originals — everything else here is new for the RateSync UI).
// ─────────────────────────────────────────────────────────────────────────

/// A single "brand · date · price" row inside the "Same Material" comparison
/// list on the detail screen (e.g. Dalmia / Ramco / Ultratech for OPC 53).
class BrandRate {
  final String brand;
  final String source; // e.g. "TN PWD 2025-26", "Supplier quote"
  final DateTime date;
  final double rateINR;
  final bool isCurrent; // true = the brand currently selected/shown

  const BrandRate({
    required this.brand,
    required this.source,
    required this.date,
    required this.rateINR,
    this.isCurrent = false,
  });
}

/// One point on the 6-month trend sparkline (month label + rate).
class TrendPoint {
  final String label; // "Dec", "Feb", "Apr", "May" ...
  final double value;
  const TrendPoint(this.label, this.value);
}

class MaterialRate {
  final String materialCode;
  final String materialName;
  final String brand;
  final String spec; // "Bag 50 kg", "kg", "sq.ft" etc — shown under the name
  final String category; // "Cement", "Steel", "Sand", "Bricks", "Tiles"...
  final String unit;

  double rateINR;
  double? previousRateINR;
  double gstPercent;
  DateTime? validTill;
  DateTime lastUpdated;
  String source;
  String? description; // e.g. "Most common structural cement"
  bool autoSynced;
  bool isStale;

  List<TrendPoint> trend;
  List<BrandRate> otherBrands; // comparison rows on the detail screen

  /// Quantity of this material already used/planned on the current site's
  /// BOQ. When set, the detail screen shows a "Switch to X and save ₹Y"
  /// banner if a cheaper brand exists (savings = quantity × price diff).
  double? boqQuantity;

  MaterialRate({
    required this.materialCode,
    required this.materialName,
    this.brand = '',
    this.spec = '',
    this.category = 'Other',
    required this.unit,
    required this.rateINR,
    this.previousRateINR,
    this.gstPercent = 18,
    this.validTill,
    required this.lastUpdated,
    required this.source,
    this.description,
    this.autoSynced = false,
    this.isStale = false,
    List<TrendPoint>? trend,
    List<BrandRate>? otherBrands,
    this.boqQuantity,
  })  : trend = trend ?? [],
        otherBrands = otherBrands ?? [];

  double get gstAmount => rateINR * gstPercent / 100;

  double get landedRate => rateINR + gstAmount;

  /// Landed rate expressed per base unit weight/qty if you track kg-equivalent
  /// pricing; falls back to null when there's nothing to compute against.
  double? landedPerUnit(double? unitsPerPack) {
    if (unitsPerPack == null || unitsPerPack == 0) return null;
    return landedRate / unitsPerPack;
  }

  double? get changePercent {
    if (previousRateINR == null || previousRateINR == 0) return null;
    return ((rateINR - previousRateINR!) / previousRateINR!) * 100;
  }

  double? get changeAmount {
    if (previousRateINR == null) return null;
    return rateINR - previousRateINR!;
  }
}