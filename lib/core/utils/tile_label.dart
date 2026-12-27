/// Font size for a label under an icon tile. The words wrap over two lines, but
/// one long word ("Бронирования", "შეთავაზებები") broke in the middle: past
/// [fits] letters, shrink just enough to keep it whole.
double tileLabelSize(String label, {double base = 11, int fits = 10}) {
  final longest = label.split(RegExp(r'\s+')).fold<int>(0, (n, w) => w.length > n ? w.length : n);
  return longest <= fits ? base : (base * fits / longest).clamp(8, base).toDouble();
}
