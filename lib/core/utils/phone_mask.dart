/// Masked-phone display for the OTP screens.
///
/// The API's mask historically kept too many digits and, rendered inside an
/// RTL sentence, the '+' and digit runs shuffled into nonsense like
/// "567*****966565+". This rebuilds any server mask into a canonical
/// "+966 5*****123" and wraps it in a Unicode LTR isolate (U+2066…U+2069)
/// so Arabic text around it can never reorder the pieces.
String formatMaskedPhone(String? raw) {
  final s = (raw ?? '').trim();
  if (s.isEmpty) return '';

  // Mockup Otp: «+966 55 ••• 4567» — country code, the head digits the
  // server kept (up to 2), dots, then every trailing digit it kept.
  final star = s.indexOf(RegExp(r'[*•]'));
  String headRaw = star < 0 ? s : s.substring(0, star);
  final tailRaw = star < 0 ? '' : s.substring(s.lastIndexOf(RegExp(r'[*•]')) + 1);
  var head = headRaw.replaceAll(RegExp(r'[^0-9]'), '');
  final tail = tailRaw.replaceAll(RegExp(r'[^0-9]'), '');
  if (head.startsWith('00966')) {
    head = head.substring(5);
  } else if (head.startsWith('966')) {
    head = head.substring(3);
  }
  if (head.startsWith('0')) head = head.substring(1);
  final String masked;
  if (star < 0) {
    // Unmasked number: keep the same shape.
    final d = head;
    masked = d.length >= 6
        ? '+966 ${d.substring(0, 2)} ••• ${d.substring(d.length - 4)}'
        : s;
  } else if (head.isNotEmpty || tail.isNotEmpty) {
    final h = head.length > 2 ? head.substring(0, 2) : head;
    masked = '+966 ${h.isEmpty ? '' : '$h '}•••${tail.isEmpty ? '' : ' $tail'}';
  } else {
    masked = s; // nothing recognizable — show as-is (still LTR-isolated)
  }
  return '\u2066$masked\u2069';
}
