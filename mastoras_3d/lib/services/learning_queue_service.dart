import 'dart:convert';
import 'package:http/http.dart' as http;

/// Represents an out-of-catalog user query stored immediately as a private
/// draft for team review and admin approval before becoming public.
class PendingLearningItem {
  final String id;
  final String userQuery;
  final String createdTitle;
  final String categoryId;
  final bool isHighRisk;
  final String status;
  final DateTime createdAt;

  const PendingLearningItem({
    required this.id,
    required this.userQuery,
    required this.createdTitle,
    required this.categoryId,
    required this.isHighRisk,
    this.status = 'private_draft',
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'userQuery': userQuery,
        'createdTitle': createdTitle,
        'categoryId': categoryId,
        'isHighRisk': isHighRisk,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
      };

  factory PendingLearningItem.fromJson(Map<String, dynamic> json) {
    return PendingLearningItem(
      id: (json['id'] ?? '').toString(),
      userQuery: (json['userQuery'] ?? '').toString(),
      createdTitle: (json['createdTitle'] ?? '').toString(),
      categoryId: (json['categoryId'] ?? 'home_general').toString(),
      isHighRisk: json['isHighRisk'] == true,
      status: (json['status'] ?? 'private_draft').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? DateTime.now(),
    );
  }
}

/// Optional queue sync service for private learning drafts.
/// Configure at build time with `--dart-define=LEARNING_ENDPOINT=https://...`.
class LearningQueueService {
  static const String learningEndpoint = String.fromEnvironment('LEARNING_ENDPOINT');

  static bool get hasLiveEndpoint => learningEndpoint.trim().isNotEmpty;

  static Future<bool> submitDraft(PendingLearningItem item) async {
    if (!hasLiveEndpoint) return false;
    final uri = Uri.tryParse(learningEndpoint.trim());
    if (uri == null) return false;

    try {
      final resp = await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(item.toJson()),
          )
          .timeout(const Duration(seconds: 6));
      return resp.statusCode >= 200 && resp.statusCode < 300;
    } catch (_) {
      return false;
    }
  }
}
