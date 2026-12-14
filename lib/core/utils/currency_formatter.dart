String formatRupiah(num value) {
  final digits = value.round().abs().toString();
  final grouped = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    grouped.write(digits[index]);
    final remaining = digits.length - index - 1;
    if (remaining > 0 && remaining % 3 == 0) grouped.write('.');
  }
  final sign = value < 0 ? '-' : '';
  return '$sign${'Rp '}$grouped';
}
