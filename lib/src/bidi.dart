/// Wraps [text] so it keeps its left-to-right order inside Arabic text.
///
/// Without it, a phone number such as `+20 100 123 4567` shows its plus sign
/// and its groups in the wrong order in a right-to-left paragraph. The wrapping
/// characters are invisible (U+2066 and U+2069): use the result for display,
/// and keep the original [text] for storage and for `tel:` links.
String isolateLtr(String text) => '\u2066$text\u2069';
