/// Typographic characters AI models like to emit that the app font can't
/// draw (they'd show as tofu or underscores), mapped to plain ones.
abstract final class PlainText {
  static final _unsupported = RegExp('[‐‑   ]');

  static String of(String s) => s.replaceAllMapped(
    _unsupported,
    (m) => m[0] == '‐' || m[0] == '‑' ? '-' : ' ',
  );
}
