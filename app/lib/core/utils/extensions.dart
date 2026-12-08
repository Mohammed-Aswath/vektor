// Utility extensions on String and JSON maps.

extension StringCasingExtension on String {
  String toCapitalized() => length > 0 ? '${this[0].toUpperCase()}${substring(1).toLowerCase()}' : '';
  String toTitleCase() => replaceAll(RegExp(' +'), ' ').split(' ').map((str) => str.toCapitalized()).join(' ');
}

extension SectorSpecificJsonExtension on Map<String, dynamic>? {
  double? get goldInrPerGram {
    if (this == null) return null;
    final val = this!['gold_inr_per_gram'];
    if (val is num) return val.toDouble();
    return null;
  }

  double? get brentInr {
    if (this == null) return null;
    final val = this!['brent_inr'];
    if (val is num) return val.toDouble();
    return null;
  }

  double? get usdInr {
    if (this == null) return null;
    final val = this!['usd_inr'];
    if (val is num) return val.toDouble();
    return null;
  }

  double? get peRatio {
    if (this == null) return null;
    final val = this!['pe_ratio'];
    if (val is num) return val.toDouble();
    return null;
  }

  double? get medianPe {
    if (this == null) return null;
    final val = this!['median_pe'];
    if (val is num) return val.toDouble();
    return null;
  }

  double? get realYield {
    if (this == null) return null;
    final val = this!['real_yield'];
    if (val is num) return val.toDouble();
    return null;
  }

  double? get eiaInventoryChangeMb {
    if (this == null) return null;
    final val = this!['eia_inventory_change_mb'];
    if (val is num) return val.toDouble();
    return null;
  }
}
