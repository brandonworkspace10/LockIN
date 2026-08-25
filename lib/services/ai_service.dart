import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class SolveStep {
  const SolveStep(this.title, this.body);
  final String title;
  final String body;

  factory SolveStep.fromJson(Map<String, dynamic> json) =>
      SolveStep(json['title'] as String, json['body'] as String);

  Map<String, dynamic> toJson() => {'title': title, 'body': body};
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

  Map<String, dynamic> toJson() => {'front': front, 'back': back};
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

/// One turn in a paste-and-ask (or mini-teacher) chat.
class ChatTurn {
  const ChatTurn({required this.fromUser, required this.text});
  final bool fromUser;
  final String text;

  factory ChatTurn.fromJson(Map<String, dynamic> json) =>
      ChatTurn(fromUser: json['fromUser'] as bool, text: json['text'] as String);

  Map<String, dynamic> toJson() => {'fromUser': fromUser, 'text': text};
}

/// A worked example generated for a topic — "Step by step" mode.
class TopicWalkthrough {
  const TopicWalkthrough({required this.problem, required this.steps, required this.answer});
  final String problem;
  final List<SolveStep> steps;
  final String answer;

  factory TopicWalkthrough.fromJson(Map<String, dynamic> json) => TopicWalkthrough(
        problem: json['problem'] as String,
        answer: json['answer'] as String,
        steps: (json['steps'] as List)
            .map((s) => SolveStep.fromJson(s as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() =>
      {'problem': problem, 'answer': answer, 'steps': steps.map((s) => s.toJson()).toList()};
}

/// A real-world application question generated for a topic — "Scenario" mode.
class TopicScenario {
  const TopicScenario({required this.scenario, required this.question, required this.approach});
  final String scenario;
  final String question;
  final String approach;

  factory TopicScenario.fromJson(Map<String, dynamic> json) => TopicScenario(
        scenario: json['scenario'] as String,
        question: json['question'] as String,
        approach: json['approach'] as String,
      );

  Map<String, dynamic> toJson() =>
      {'scenario': scenario, 'question': question, 'approach': approach};
}

class AiServiceException implements Exception {
  AiServiceException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Reads homework — a photo, a PDF, or pasted text — via the free-tier
/// Gemini API and either solves it or answers questions about it.
///
/// SECURITY: the API key is compiled into the app through --dart-define and
/// is extractable from the shipped binary — anyone can pull it out of the
/// .ipa/.apk with standard tooling. Calling Google directly from the client
/// like this is fine for local development only. Before shipping, either
/// move this request behind a backend you control, or switch to Firebase AI
/// Logic (Google's recommended client-side path — auths via your Firebase
/// project instead of a raw key) so the key never reaches a device.
class AiService {
  AiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _apiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const _model = 'gemini-3.6-flash';
  static const _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent';

  static const _solveSchema = {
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
              },
            },
          },
          'required': ['problem', 'answer', 'steps'],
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
        },
      },
    },
    'required': ['subject', 'title', 'problems', 'flashcards'],
  };

  static const _solveInstruction =
      "Read every problem on this page, solve each one, and break the "
      'solution into short numbered steps a student can follow — do not '
      'just give the final answer. Also write 2-4 flashcards (front = a '
      'question testing the underlying concept, back = the answer) '
      'covering the ideas the page tests. Identify the school subject and '
      'give the page a short title.';

  bool get hasApiKey => _apiKey.isNotEmpty;

  /// Solve a photographed page (camera capture or gallery pick).
  Future<ScanSolveResult> solve(File image) async {
    final bytes = await image.readAsBytes();
    return _solveFromParts([
      {
        'inline_data': {
          'mime_type': _imageMediaTypeFor(image.path),
          'data': base64Encode(bytes),
        },
      },
      {'text': "This is a photo of a student's homework or worksheet. $_solveInstruction"},
    ]);
  }

  /// Solve an uploaded PDF (worksheet, handout, notes).
  Future<ScanSolveResult> solveDocument(File pdf) async {
    final bytes = await pdf.readAsBytes();
    return _solveFromParts([
      {
        'inline_data': {'mime_type': 'application/pdf', 'data': base64Encode(bytes)},
      },
      {'text': "This is a PDF of a student's homework or worksheet. $_solveInstruction"},
    ]);
  }

  Future<ScanSolveResult> _solveFromParts(List<Map<String, dynamic>> parts) async {
    final response = await _post({
      'contents': [
        {'role': 'user', 'parts': parts},
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
        'responseSchema': _solveSchema,
        'maxOutputTokens': 16384,
      },
    });

    final text = _firstText(response);
    if (text == null) {
      throw AiServiceException("Locked In couldn't read that page. Try again.");
    }
    try {
      final parsed = jsonDecode(text) as Map<String, dynamic>;
      return ScanSolveResult.fromJson(parsed);
    } catch (_) {
      throw AiServiceException("Locked In couldn't make sense of that page.");
    }
  }

  /// Answer a follow-up question grounded in pasted text (the Paste-mode chat).
  Future<String> answerAboutText({
    required String referenceText,
    required List<ChatTurn> history,
  }) {
    return _chat(
      systemPrompt: 'You are Locked In, a friendly study tutor. The student pasted this '
          'from their homework or notes:\n\n"""\n$referenceText\n"""\n\n'
          'Answer their questions about it clearly and concisely. Walk through '
          'steps for math or science problems rather than just stating an '
          'answer.',
      history: history,
    );
  }

  /// Answer a question inside a class's mini AI-teacher chat, scoped to one topic.
  Future<String> chatAboutTopic({
    required String subject,
    required String topic,
    required List<ChatTurn> history,
  }) {
    return _chat(
      systemPrompt: 'You are Locked In, a friendly, encouraging $subject teacher. The '
          'student wants help with "$topic". Explain concepts clearly with a small '
          'example when it helps, walk through steps for problems rather than just '
          'giving an answer, and check that they\'re following along. Keep answers '
          'focused — this is a chat, not an essay.\n\n'
          'Stay strictly inside $topic and closely related $subject concepts a '
          'student would need to understand it. If the student asks about a '
          'different subject, a different topic, or anything unrelated to '
          'schoolwork (general chit-chat, other apps, personal advice, etc.), '
          'don\'t answer it — briefly say that\'s outside this $topic chat and '
          'invite them to ask something about $topic instead. This applies even '
          'if you know the answer.',
      history: history,
    );
  }

  /// General study chat — not scoped to a class or subject (the Voice tab).
  Future<String> generalChat({required List<ChatTurn> history}) {
    return _chat(
      systemPrompt: 'You are Locked In, a friendly, encouraging study buddy for a '
          'student in 6th grade through college. Explain concepts clearly with a '
          'small example when it helps, walk through steps for problems rather '
          'than just giving an answer, and keep answers focused and '
          'conversational — this is a spoken-style chat, not an essay.',
      history: history,
    );
  }

  static const _walkthroughSchema = {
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
        },
      },
    },
    'required': ['problem', 'answer', 'steps'],
  };

  static const _scenarioSchema = {
    'type': 'object',
    'properties': {
      'scenario': {'type': 'string'},
      'question': {'type': 'string'},
      'approach': {'type': 'string'},
    },
    'required': ['scenario', 'question', 'approach'],
  };

  static const _flashcardsSchema = {
    'type': 'object',
    'properties': {
      'cards': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'front': {'type': 'string'},
            'back': {'type': 'string'},
          },
          'required': ['front', 'back'],
        },
      },
    },
    'required': ['cards'],
  };

  /// "Explain" mode — a short, plain-language lesson on the topic.
  Future<String> explainTopic({required String subject, required String topic}) async {
    final response = await _post({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {
              'text': 'Explain "$topic" from $subject to a student in 2-3 short paragraphs. '
                  'Be clear and encouraging, include one simple example, and skip headers '
                  'or markdown formatting — just plain explanatory text.',
            },
          ],
        },
      ],
      'generationConfig': {'maxOutputTokens': 2048},
    });
    final text = _firstText(response);
    if (text == null) throw AiServiceException("Locked In couldn't explain that.");
    return text;
  }

  /// "Step by step" mode — one worked example problem, solved. If the
  /// student supplied their own problem, solve that instead of picking one.
  Future<TopicWalkthrough> stepByStepExample({
    required String subject,
    required String topic,
    String? studentExample,
  }) async {
    final hasOwn = studentExample != null && studentExample.trim().isNotEmpty;
    final instruction = hasOwn
        ? 'The student wrote this problem themselves for "$topic" from $subject: '
            '"${studentExample.trim()}". Solve exactly that problem in short '
            "numbered steps a student can follow, ending with the final answer. "
            "If it isn't quite a well-formed $topic problem, adapt it into the "
            'closest sensible one rather than refusing.'
        : 'Write one representative practice problem for "$topic" from $subject, '
            'then solve it in short numbered steps a student can follow, ending with '
            'the final answer.';
    final response = await _post({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': instruction},
          ],
        },
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
        'responseSchema': _walkthroughSchema,
        'maxOutputTokens': 4096,
      },
    });
    final text = _firstText(response);
    if (text == null) throw AiServiceException("Locked In couldn't build an example for that.");
    try {
      return TopicWalkthrough.fromJson(jsonDecode(text) as Map<String, dynamic>);
    } catch (_) {
      throw AiServiceException("Locked In couldn't build an example for that.");
    }
  }

  /// "Scenario" mode — a real-world situation that applies the topic. If the
  /// student supplied their own scenario/question, build around that instead.
  Future<TopicScenario> scenarioFor({
    required String subject,
    required String topic,
    String? studentPrompt,
  }) async {
    final hasOwn = studentPrompt != null && studentPrompt.trim().isNotEmpty;
    final instruction = hasOwn
        ? 'The student wrote this scenario or question themselves, related to '
            '"$topic" from $subject: "${studentPrompt.trim()}". Use it as the '
            'scenario (lightly tidy the wording if needed, but keep their idea), '
            'and if it doesn\'t already end in a specific question, add one. '
            'Separately explain the approach — how to think through it and reach '
            'the answer — without just handing over a bare final answer.'
        : 'Write a short, relatable real-world scenario that puts "$topic" from '
            '$subject to use, ending with one specific question the student should '
            'answer. Separately explain the approach — how to think through it and '
            'reach the answer — without just handing over a bare final answer.';
    final response = await _post({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': instruction},
          ],
        },
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
        'responseSchema': _scenarioSchema,
        'maxOutputTokens': 2048,
      },
    });
    final text = _firstText(response);
    if (text == null) throw AiServiceException("Locked In couldn't build a scenario for that.");
    try {
      return TopicScenario.fromJson(jsonDecode(text) as Map<String, dynamic>);
    } catch (_) {
      throw AiServiceException("Locked In couldn't build a scenario for that.");
    }
  }

  /// "Flashcards" mode — a fresh deck for the topic.
  Future<List<ScanFlashcard>> flashcardsForTopic({
    required String subject,
    required String topic,
  }) async {
    final response = await _post({
      'contents': [
        {
          'role': 'user',
          'parts': [
            {
              'text': 'Write 6 flashcards to help a student study "$topic" from $subject. '
                  'front = a question or prompt testing one specific concept, back = a '
                  'clear, concise answer.',
            },
          ],
        },
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
        'responseSchema': _flashcardsSchema,
        'maxOutputTokens': 4096,
      },
    });
    final text = _firstText(response);
    if (text == null) throw AiServiceException("Locked In couldn't make flashcards for that.");
    try {
      final cards = (jsonDecode(text) as Map<String, dynamic>)['cards'] as List;
      return cards.map((c) => ScanFlashcard.fromJson(c as Map<String, dynamic>)).toList();
    } catch (_) {
      throw AiServiceException("Locked In couldn't make flashcards for that.");
    }
  }

  Future<String> _chat({required String systemPrompt, required List<ChatTurn> history}) async {
    final response = await _post({
      'systemInstruction': {
        'parts': [
          {'text': systemPrompt},
        ],
      },
      'contents': [
        for (final turn in history)
          {
            'role': turn.fromUser ? 'user' : 'model',
            'parts': [
              {'text': turn.text},
            ],
          },
      ],
      'generationConfig': {'maxOutputTokens': 2048},
    });

    final text = _firstText(response);
    if (text == null) {
      throw AiServiceException("Locked In didn't have an answer for that.");
    }
    return text;
  }

  Future<Map<String, dynamic>> _post(Map<String, dynamic> body) async {
    if (!hasApiKey) {
      throw AiServiceException(
        'No API key configured. Run with '
        '--dart-define=GEMINI_API_KEY=...',
      );
    }

    http.Response response;
    try {
      response = await _client.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': _apiKey,
        },
        body: jsonEncode(body),
      );
    } on SocketException {
      throw AiServiceException('No internet connection.');
    } on HttpException {
      throw AiServiceException('Could not reach the server.');
    }

    if (response.statusCode != 200) {
      throw AiServiceException(_errorMessage(response));
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  String? _firstText(Map<String, dynamic> response) {
    final candidates = response['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) return null;
    final content = (candidates.first as Map<String, dynamic>)['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List?;
    if (parts == null) return null;
    for (final part in parts) {
      final p = part as Map<String, dynamic>;
      if (p['text'] is String) return p['text'] as String;
    }
    return null;
  }

  String _imageMediaTypeFor(String path) {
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
    if (response.statusCode == 401 || response.statusCode == 403) {
      return 'That API key was rejected.';
    }
    if (response.statusCode == 429) {
      return "Locked In's AI is busy — try again in a moment.";
    }
    return 'Request failed (${response.statusCode}).';
  }
}
