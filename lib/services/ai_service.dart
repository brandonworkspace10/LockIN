import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class SolveStep {
  const SolveStep(this.title, this.body);
  final String title;
  final String body;

  factory SolveStep.fromJson(Map<String, dynamic> json) =>
      SolveStep(json['title'] as String, json['body'] as String);
}

class ScanProblem {
  const ScanProblem(this.problem, this.answer, this.steps);
  final String problem;
  final String answer;
  final List<SolveStep> steps;

  factory ScanProblem.fromJson(Map<String, dynamic> json) => ScanProblem(
        json['problem'] as String,
        json['answer'] as String,
        (json['steps'] as List)
            .map((s) => SolveStep.fromJson(s as Map<String, dynamic>))
            .toList(),
      );
}

class ScanFlashcard {
  const ScanFlashcard(this.front, this.back);
  final String front;
  final String back;

  factory ScanFlashcard.fromJson(Map<String, dynamic> json) =>
      ScanFlashcard(json['front'] as String, json['back'] as String);
}

class ScanSolveResult {
  const ScanSolveResult({
    required this.subject,
    required this.title,
    required this.problems,
    required this.flashcards,
  });
  final String subject;
  final String title;
  final List<ScanProblem> problems;
  final List<ScanFlashcard> flashcards;

  factory ScanSolveResult.fromJson(Map<String, dynamic> json) => ScanSolveResult(
        subject: json['subject'] as String,
        title: json['title'] as String,
        problems: (json['problems'] as List)
            .map((p) => ScanProblem.fromJson(p as Map<String, dynamic>))
            .toList(),
        flashcards: (json['flashcards'] as List)
            .map((f) => ScanFlashcard.fromJson(f as Map<String, dynamic>))
            .toList(),
      );
}

class AiServiceException implements Exception {
  AiServiceException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Reads a photographed homework page and solves it, via the Claude API.
///
/// SECURITY: the API key is compiled into the app through --dart-define and
/// is extractable from the shipped binary — anyone can pull it out of the
/// .ipa/.apk with standard tooling. Calling Anthropic directly from the
/// client like this is fine for local development only. Before shipping,
/// move this request behind a backend you control (it holds the key and
/// forwards the image) so the key never reaches a device.
class AiService {
  AiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _apiKey = String.fromEnvironment('ANTHROPIC_API_KEY');
  static const _endpoint = 'https://api.anthropic.com/v1/messages';
  static const _model = 'claude-opus-5';

  static const _schema = {
    'type': 'object',
    'properties': {
      'subject': {'type': 'string'},
      'title': {'type': 'string'},
      'problems': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'problem': {'type': 'string'},
            'answer': {'type': 'string'},
            'steps': {
              'type': 'array',
              'items': {
                'type': 'object',
                'properties': {
                  'title': {'type': 'string'},
                  'body': {'type': 'string'},
                },
                'required': ['title', 'body'],
                'additionalProperties': false,
              },
            },
          },
          'required': ['problem', 'answer', 'steps'],
          'additionalProperties': false,
        },
      },
      'flashcards': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'front': {'type': 'string'},
            'back': {'type': 'string'},
          },
          'required': ['front', 'back'],
          'additionalProperties': false,
        },
      },
    },
    'required': ['subject', 'title', 'problems', 'flashcards'],
    'additionalProperties': false,
  };

  bool get hasApiKey => _apiKey.isNotEmpty;

  Future<ScanSolveResult> solve(File image) async {
    if (!hasApiKey) {
      throw AiServiceException(
        'No API key configured. Run with '
        '--dart-define=ANTHROPIC_API_KEY=sk-ant-...',
      );
    }

    final bytes = await image.readAsBytes();

    http.Response response;
    try {
      response = await _client.post(
        Uri.parse(_endpoint),
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': _apiKey,
          'anthropic-version': '2023-06-01',
        },
        body: jsonEncode({
          'model': _model,
          'max_tokens': 16000,
          'output_config': {
            'format': {'type': 'json_schema', 'schema': _schema},
          },
          'messages': [
            {
              'role': 'user',
              'content': [
                {
                  'type': 'image',
                  'source': {
                    'type': 'base64',
                    'media_type': _mediaTypeFor(image.path),
                    'data': base64Encode(bytes),
                  },
                },
                {
                  'type': 'text',
                  'text':
                      "This is a photo of a student's homework or worksheet. "
                      'Read every problem on the page, solve each one, and '
                      'break the solution into short numbered steps a '
                      'student can follow — do not just give the final '
                      'answer. Also write 2-4 flashcards (front = a '
                      'question testing the underlying concept, back = the '
                      'answer) covering the ideas the page tests. Identify '
                      'the school subject and give the page a short title.',
                },
              ],
            },
          ],
        }),
      );
    } on SocketException {
      throw AiServiceException('No internet connection.');
    } on HttpException {
      throw AiServiceException('Could not reach the server.');
    }

    if (response.statusCode != 200) {
      throw AiServiceException(_errorMessage(response));
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final content = data['content'] as List;
    Map<String, dynamic>? textBlock;
    for (final block in content) {
      final b = block as Map<String, dynamic>;
      if (b['type'] == 'text') {
        textBlock = b;
        break;
      }
    }

    if (textBlock == null) {
      throw AiServiceException("Locked In couldn't read that page. Try again.");
    }

    try {
      final parsed = jsonDecode(textBlock['text'] as String) as Map<String, dynamic>;
      return ScanSolveResult.fromJson(parsed);
    } catch (_) {
      throw AiServiceException("Locked In couldn't make sense of that page.");
    }
  }

  String _mediaTypeFor(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.heic') || lower.endsWith('.heif')) return 'image/heic';
    return 'image/jpeg';
  }

  String _errorMessage(http.Response response) {
    try {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final error = data['error'] as Map<String, dynamic>?;
      final message = error?['message'] as String?;
      if (message != null) return message;
    } catch (_) {
      // fall through to the generic message below
    }
    if (response.statusCode == 401) return 'That API key was rejected.';
    if (response.statusCode == 429) return "Locked In's AI is busy — try again in a moment.";
    return 'Request failed (${response.statusCode}).';
  }
}
