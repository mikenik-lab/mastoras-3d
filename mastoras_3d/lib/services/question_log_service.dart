import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

/// Single user question stored in the Help Home questions archive.
class QuestionLogEntry {
  final String id;
  final String text;
  final String issueId;
  final String issueTitle;
  final bool wasUnknown;
  final bool isHighRisk;
  final DateTime createdAt;

  const QuestionLogEntry({
    required this.id,
    required this.text,
    required this.issueId,
    required this.issueTitle,
    required this.wasUnknown,
    required this.isHighRisk,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'issueId': issueId,
        'issueTitle': issueTitle,
        'wasUnknown': wasUnknown,
        'isHighRisk': isHighRisk,
        'createdAt': createdAt.toIso8601String(),
      };
}

/// Keeps all user questions exported as JSON (matching `all_questions.json`)
/// and sends them automatically to either:
/// 1) A custom endpoint configured via `--dart-define=QUESTIONS_ENDPOINT=https://...`
/// 2) Built-in Netlify Forms (`help-home-questions`) when hosted on Web (non-localhost).
class QuestionLogService {
  static const String endpoint = String.fromEnvironment('QUESTIONS_ENDPOINT');
  static const String netlifyFormName = 'help-home-questions';

  static bool get hasLiveEndpoint => endpoint.trim().isNotEmpty;

  static bool get useNetlifyForms {
    if (!kIsWeb || hasLiveEndpoint) return false;
    final host = Uri.base.host.toLowerCase();
    if (host.isEmpty || host == 'localhost' || host == '127.0.0.1') {
      return false;
    }
    return true;
  }

  static bool get hasRemoteSink => hasLiveEndpoint || useNetlifyForms;

  static String toPrettyJson(List<QuestionLogEntry> entries) {
    final encoder = const JsonEncoder.withIndent('  ');
    return encoder.convert(entries.map((e) => e.toJson()).toList());
  }

  /// URL-encoded payload compatible with Netlify Forms AJAX submissions.
  static Map<String, String> toFormFields(QuestionLogEntry entry) => {
        'form-name': netlifyFormName,
        'bot-field': '',
        'createdAt': entry.createdAt.toIso8601String(),
        'id': entry.id,
        'text': entry.text,
        'issueId': entry.issueId,
        'issueTitle': entry.issueTitle,
        'wasUnknown': entry.wasUnknown.toString(),
        'isHighRisk': entry.isHighRisk.toString(),
      };

  static String encodeFormBody(Map<String, String> fields) => fields.entries
      .map(
        (e) =>
            '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
      )
      .join('&');

  static Future<bool> submitEntry(QuestionLogEntry entry) async {
    if (hasLiveEndpoint) {
      final uri = Uri.tryParse(endpoint.trim());
      if (uri == null) return false;

      try {
        final isAppsScript = uri.host.contains('script.google.com');
        final resp = await http
            .post(
              uri,
              headers: {
                'Content-Type': isAppsScript
                    ? 'text/plain;charset=utf-8'
                    : 'application/json',
              },
              body: jsonEncode(entry.toJson()),
            )
            .timeout(const Duration(seconds: 8));
        return resp.statusCode >= 200 && resp.statusCode < 400;
      } catch (_) {
        return false;
      }
    }

    if (useNetlifyForms) {
      try {
        final uri = Uri.base.resolve('/');
        final resp = await http
            .post(
              uri,
              headers: const {
                'Content-Type': 'application/x-www-form-urlencoded',
              },
              body: encodeFormBody(toFormFields(entry)),
            )
            .timeout(const Duration(seconds: 8));
        return resp.statusCode >= 200 && resp.statusCode < 400;
      } catch (_) {
        return false;
      }
    }

    return false;
  }
}
