/// One OpenAI-compatible chat endpoint Obsidia can talk to.
class AiProvider {
  const AiProvider({
    required this.name,
    required this.baseUrl,
    required this.model,
    required this.apiKey,
    this.vision = false,
  });

  final String name;
  final String baseUrl;
  final String model;
  final String apiKey;

  /// Can read images (needed to import photos and scanned PDFs).
  final bool vision;

  Uri get chatUri => Uri.parse('$baseUrl/chat/completions');
}

/// API keys are compiled in from the gitignored `.env.local` via
/// `--dart-define-from-file=.env.local`; they never live in the repo.
abstract final class AiProviders {
  static const _groqKey = String.fromEnvironment('GROQ_AI_API_KEY');
  static const _openAiKey = String.fromEnvironment('OPENAI_API_KEY');
  static const _geminiKey = String.fromEnvironment('GEMINI_AI_API_KEY');

  /// Tried in order. Groq and Gemini come first; OpenAI is the last resort,
  /// used only once both of them fail or hit their rate/token limits.
  static List<AiProvider> get configured => [
    if (_groqKey.isNotEmpty)
      const AiProvider(
        name: 'Groq',
        baseUrl: 'https://api.groq.com/openai/v1',
        model: 'openai/gpt-oss-120b',
        apiKey: _groqKey,
      ),
    if (_geminiKey.isNotEmpty)
      const AiProvider(
        name: 'Gemini',
        baseUrl: 'https://generativelanguage.googleapis.com/v1beta/openai',
        model: 'gemini-2.5-flash',
        apiKey: _geminiKey,
        vision: true,
      ),
    if (_openAiKey.isNotEmpty)
      const AiProvider(
        name: 'OpenAI',
        baseUrl: 'https://api.openai.com/v1',
        model: 'gpt-5.4-mini',
        apiKey: _openAiKey,
        vision: true,
      ),
  ];

  static bool get available => configured.isNotEmpty;
}
