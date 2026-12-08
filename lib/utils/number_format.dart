String formatQty(double value) {
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');
}

String formatSignedVariance(double variance) {
  if (variance == 0) return '0';
  final formatted = formatQty(variance.abs());
  return variance > 0 ? '+$formatted' : '-$formatted';
}
