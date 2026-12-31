/// Masks a Saudi national ID / iqama for display: the first two and the
/// last two digits stay, the rest become dots, grouped 4·3·3 like the
/// BuyReserveUser board («1012345642» → «10•• ••• •42»). Anything that is
/// not exactly ten digits is returned unchanged (the user is still typing).
String maskNationalId(String raw) {
  final id = raw.trim();
  if (!RegExp(r'^\d{10}$').hasMatch(id)) return raw;
  return '${id.substring(0, 2)}•• ••• •${id.substring(8)}';
}
