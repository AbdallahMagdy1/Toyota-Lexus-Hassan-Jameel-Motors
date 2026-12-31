/// A car name after an attached Arabic prefix («ل{car}», «مطابقة ل{car}»).
/// Lexus model names are Latin («ES 2024»): «لES» glues the letter to the
/// code, so in Arabic a Latin name takes a tatweel and a space —
/// «لـ ES 2024», as the LexusHome board writes it. Arabic names (Toyota
/// «كامري») and other languages are unchanged.
String joinableCarName(String name, String lang) =>
    lang == 'ar' && RegExp(r'^[A-Za-z0-9]').hasMatch(name) ? 'ـ $name' : name;
