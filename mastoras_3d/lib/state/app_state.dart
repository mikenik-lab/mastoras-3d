import 'package:material_ui/material_ui.dart';
import '../data/repair_catalog.dart';
import '../models/repair_models.dart';
import '../services/diagnosis_matcher.dart';
import '../services/learning_queue_service.dart';
import '../services/question_log_service.dart';
import '../services/realtime_3d_generator.dart';
import '../services/smart_chat_engine.dart';
import '../services/voice_photo_service.dart';

class AppState extends ChangeNotifier {
  int _tabIndex = 0; // 0: Home, 1: Chat, 2: 3D, 3: Pros
  ThemeMode _themeMode = ThemeMode.light;
  bool _acceptedTerms = false;

  RepairIssue _currentIssue = RepairCatalog.issueById('cistern');
  String _currentFaultId = 'overflow_screw';
  String _selectedPartId = 'screw';
  String _selectedProType = 'Υδραυλικός';
  PickedPhoto? _attachedPhoto;

  final List<ChatEntry> _chatEntries = [];
  final Map<String, Set<int>> _completedSteps = {};
  final List<DiagnosisRecord> _history = [];
  final Map<String, RepairIssue> _customIssues = {};
  final List<PendingLearningItem> _learningQueue = [];
  final List<QuestionLogEntry> _questionLog = [];

  int get tabIndex => _tabIndex;
  ThemeMode get themeMode => _themeMode;
  bool get acceptedTerms => _acceptedTerms;
  RepairIssue get currentIssue => _currentIssue;
  RepairCategory get currentCategory => RepairCatalog.categoryById(_currentIssue.categoryId);
  DiagnosisFault get currentFault =>
      _currentIssue.faults[_currentFaultId] ?? _currentIssue.faults.values.first;
  String get selectedPartId =>
      _currentIssue.parts.containsKey(_selectedPartId)
          ? _selectedPartId
          : _currentIssue.parts.keys.first;
  String get selectedProType => _selectedProType;
  PickedPhoto? get attachedPhoto => _attachedPhoto;
  List<ChatEntry> get chatEntries => List.unmodifiable(_chatEntries);
  List<DiagnosisRecord> get history => List.unmodifiable(_history);
  List<PendingLearningItem> get learningQueue => List.unmodifiable(_learningQueue);
  List<QuestionLogEntry> get questionLog => List.unmodifiable(_questionLog);

  void acceptTerms() {
    _acceptedTerms = true;
    notifyListeners();
  }

  String exportQuestionsJson() => QuestionLogService.toPrettyJson(_questionLog);

  bool hasLearningDraftForIssue(String issueId) {
    return _learningQueue.any((item) => item.id == issueId);
  }

  AppState() {
    _startChatForIssue(_currentIssue, switchToChat: false);
  }

  void setTab(int idx) {
    _tabIndex = idx;
    notifyListeners();
  }

  void toggleTheme() {
    if (_themeMode == ThemeMode.dark) {
      _themeMode = ThemeMode.light;
    } else {
      _themeMode = ThemeMode.dark;
    }
    notifyListeners();
  }

  void setProType(String proType) {
    _selectedProType = proType;
    notifyListeners();
  }

  void setAttachedPhoto(PickedPhoto? photo) {
    _attachedPhoto = photo;
    notifyListeners();
  }

  void selectPart(String partId) {
    _selectedPartId = partId;
    notifyListeners();
  }

  Set<int> completedStepsForCurrent() {
    final key = '${_currentIssue.id}:$_currentFaultId';
    return _completedSteps.putIfAbsent(key, () => <int>{});
  }

  void toggleStep(int stepIdx) {
    final set = completedStepsForCurrent();
    if (!set.add(stepIdx)) set.remove(stepIdx);
    notifyListeners();
  }

  void openIssue(RepairIssue issue, {String? directFaultId, bool goTo3D = false}) {
    _currentIssue = issue;
    _selectedProType = RepairCatalog.categoryById(issue.categoryId).defaultProType;

    if (directFaultId != null && issue.faults.containsKey(directFaultId)) {
      _currentFaultId = directFaultId;
      _selectedPartId = currentFault.focusParts.isNotEmpty
          ? currentFault.focusParts.first
          : issue.parts.keys.first;
      _recordDiagnosis(issue, currentFault);
      if (goTo3D) {
        _tabIndex = 2;
      } else {
        _startChatForIssue(issue, switchToChat: true, directFaultId: directFaultId);
      }
      notifyListeners();
      return;
    }

    _currentFaultId = issue.defaultFaultId;
    _selectedPartId = currentFault.focusParts.isNotEmpty
        ? currentFault.focusParts.first
        : issue.parts.keys.first;
    _startChatForIssue(issue, switchToChat: !goTo3D);
    if (goTo3D) _tabIndex = 2;
    notifyListeners();
  }

  void openIssueById(String issueId, {String? directFaultId, bool goTo3D = false}) {
    final custom = _customIssues[issueId];
    if (custom != null) {
      openIssue(custom, directFaultId: directFaultId, goTo3D: goTo3D);
      return;
    }
    openIssue(
      RepairCatalog.issueById(issueId),
      directFaultId: directFaultId,
      goTo3D: goTo3D,
    );
  }

  void openLearningItem(PendingLearningItem item) {
    final custom = _customIssues[item.id];
    if (custom != null) {
      openIssue(custom, directFaultId: custom.defaultFaultId);
      return;
    }
    _activateDynamicIssue(item.userQuery);
  }

  void selectFault(String faultId) {
    if (!_currentIssue.faults.containsKey(faultId)) return;
    _currentFaultId = faultId;
    final f = currentFault;
    _selectedPartId = f.focusParts.isNotEmpty
        ? f.focusParts.first
        : _currentIssue.parts.keys.first;
    _selectedProType = f.proType;
    notifyListeners();
  }

  void resetChat() {
    _startChatForIssue(_currentIssue, switchToChat: false);
    notifyListeners();
  }

  void _startChatForIssue(
    RepairIssue issue, {
    required bool switchToChat,
    String? directFaultId,
  }) {
    _chatEntries.clear();
    final cat = RepairCatalog.categoryById(issue.categoryId);

    if (directFaultId != null && issue.faults.containsKey(directFaultId)) {
      _chatEntries.add(ChatEntry(
        isUser: false,
        text: 'Μην αγχώνεσαι — εντόπισα την κατηγορία **${cat.name} → ${issue.title}**. Πάμε να δούμε μαζί τι παίζει:',
      ));
      _chatEntries.add(ChatEntry(isUser: false, text: '', faultId: directFaultId));
    } else {
      final firstNode = issue.nodes[issue.defaultNodeId]!;
      _chatEntries.add(ChatEntry(
        isUser: false,
        text: 'Μην αγχώνεσαι — πάμε να το δούμε μαζί βήμα-βήμα για το **${issue.title}** (${cat.name}).\n${firstNode.question}',
        options: firstNode.options,
        nodeId: firstNode.id,
      ));
    }

    if (switchToChat) _tabIndex = 1;
  }

  void answerOption(DiagnosisOption opt) {
    _chatEntries.add(ChatEntry(isUser: true, text: opt.label));

    if (opt.faultId != null) {
      final fault = _currentIssue.faults[opt.faultId!];
      if (fault != null) {
        _currentFaultId = fault.id;
        _selectedPartId = fault.focusParts.isNotEmpty
            ? fault.focusParts.first
            : _currentIssue.parts.keys.first;
        _selectedProType = fault.proType;
        _recordDiagnosis(_currentIssue, fault);

        _chatEntries.add(ChatEntry(
          isUser: false,
          text: fault.isSafetyOnly
              ? 'Πρώτα η ασφάλειά σου! Ενεργοποίησα τη λειτουργία προφύλαξης — δες ήρεμα τις οδηγίες παρακάτω:'
              : 'Ωραία, έχω μια ξεκάθαρη εικόνα! Δες το 3D σχήμα και τα βήματα ή κάλεσε τεχνικό αν προτιμάς:',
        ));
        _chatEntries.add(ChatEntry(isUser: false, text: '', faultId: fault.id));
      }
      notifyListeners();
      return;
    }

    if (opt.nextNodeId != null) {
      final next = _currentIssue.nodes[opt.nextNodeId!];
      if (next != null) {
        _chatEntries.add(ChatEntry(
          isUser: false,
          text: next.question,
          options: next.options,
          nodeId: next.id,
        ));
      }
    }
    notifyListeners();
  }

  void submitFreeText(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return;

    // 1. Always prioritize emergency hazards (gas, fire, brakes, roof) with a red safety card + dynamic 3D
    if (Realtime3DGenerator.isEmergencyOverride(trimmed)) {
      _activateDynamicIssue(trimmed);
      _logQuestion(trimmed, wasUnknown: true);
      return;
    }

    // 2. Natural context-aware follow-up questions stay on the current issue without re-dumping cards!
    final match = DiagnosisMatcher.findBestMatch(trimmed);
    final isStrongTopicSwitch = match != null &&
        match.issue.id != _currentIssue.id &&
        match.score >= 4;

    if (!isStrongTopicSwitch &&
        _chatEntries.isNotEmpty &&
        SmartChatEngine.isFollowUp(trimmed, currentIssue: _currentIssue)) {
      _handleFollowUp(trimmed);
      _logQuestion(trimmed, wasUnknown: false);
      return;
    }

    // 3. For out-of-catalog objects or weak generic matches, synthesize a live 3D model!
    if (match == null || match.score < 4 || Realtime3DGenerator.prefersDynamicScene(trimmed)) {
      _activateDynamicIssue(trimmed);
      _logQuestion(trimmed, wasUnknown: true);
      return;
    }

    if (match.issue.id != _currentIssue.id) {
      _currentIssue = match.issue;
      _selectedProType = RepairCatalog.categoryById(match.issue.categoryId).defaultProType;
      _chatEntries.add(ChatEntry(isUser: true, text: trimmed));

      if (match.directFaultId != null) {
        _currentFaultId = match.directFaultId!;
        final f = currentFault;
        _selectedPartId = f.focusParts.isNotEmpty ? f.focusParts.first : match.issue.parts.keys.first;
        _recordDiagnosis(match.issue, f);
        _chatEntries.add(ChatEntry(
          isUser: false,
          text: 'Μην αγχώνεσαι — το έπιασα! Άλλαξα σε **${match.issue.title}** και βρήκα την πιο πιθανή αιτία:',
        ));
        _chatEntries.add(ChatEntry(isUser: false, text: '', faultId: f.id));
      } else {
        final node = match.issue.nodes[match.issue.defaultNodeId]!;
        _chatEntries.add(ChatEntry(
          isUser: false,
          text: 'Κατάλαβα ότι μιλάμε για **${match.issue.title}** — πάμε να το δούμε μαζί!\n${node.question}',
          options: node.options,
          nodeId: node.id,
        ));
      }
      _tabIndex = 1;
      _logQuestion(trimmed, wasUnknown: false);
      notifyListeners();
      return;
    }

    // Same issue: if a specific directFault matches, show it; otherwise answer naturally!
    if (match.directFaultId != null && match.directFaultId != _currentFaultId) {
      _chatEntries.add(ChatEntry(isUser: true, text: trimmed));
      _currentFaultId = match.directFaultId!;
      final f = currentFault;
      _selectedPartId = f.focusParts.isNotEmpty ? f.focusParts.first : _currentIssue.parts.keys.first;
      _recordDiagnosis(_currentIssue, f);
      _chatEntries.add(ChatEntry(
        isUser: false,
        text: 'Από αυτό που μου περιέγραψες, δες τι είναι πιο πιθανό να συμβαίνει:',
      ));
      _chatEntries.add(ChatEntry(isUser: false, text: '', faultId: f.id));
      _logQuestion(trimmed, wasUnknown: false);
      notifyListeners();
      return;
    }

    _handleFollowUp(trimmed);
    _logQuestion(trimmed, wasUnknown: false);
  }

  void _logQuestion(String rawText, {required bool wasUnknown}) {
    final entry = QuestionLogEntry(
      id: 'q_${DateTime.now().microsecondsSinceEpoch}',
      text: rawText,
      issueId: _currentIssue.id,
      issueTitle: _currentIssue.title,
      wasUnknown: wasUnknown,
      isHighRisk: currentFault.isHighRisk,
      createdAt: DateTime.now(),
    );
    _questionLog.insert(0, entry);
    if (QuestionLogService.hasRemoteSink) {
      QuestionLogService.submitEntry(entry);
    }
  }

  void _handleFollowUp(String trimmed) {
    _chatEntries.add(ChatEntry(isUser: true, text: trimmed));
    final reply = SmartChatEngine.replyLocal(
      rawMessage: trimmed,
      issue: _currentIssue,
      fault: currentFault,
      history: _chatEntries,
    );
    _chatEntries.add(ChatEntry(isUser: false, text: reply));
    _tabIndex = 1;
    notifyListeners();

    if (SmartChatEngine.hasLiveAiEndpoint) {
      SmartChatEngine.fetchAiReply(
        rawMessage: trimmed,
        issue: _currentIssue,
        fault: currentFault,
        history: _chatEntries,
      ).then((aiReply) {
        if (aiReply != null && aiReply.isNotEmpty) {
          _chatEntries.add(ChatEntry(isUser: false, text: aiReply));
          notifyListeners();
        }
      });
    }
  }

  void _activateDynamicIssue(String rawText) {
    final result = Realtime3DGenerator.generate(rawText);
    _customIssues[result.issue.id] = result.issue;
    _currentIssue = result.issue;
    _currentFaultId = result.faultId;
    final f = currentFault;
    _selectedPartId = f.focusParts.isNotEmpty
        ? f.focusParts.first
        : result.issue.parts.keys.first;
    _selectedProType = f.proType;
    _recordDiagnosis(result.issue, f);
    _enqueueLearningDraft(rawText, result.issue, f);

    _chatEntries.add(ChatEntry(isUser: true, text: rawText));
    _chatEntries.add(ChatEntry(
      isUser: false,
      text: '${result.warmReply}\n\nΣου έφτιαξα ένα απλό σχήμα ειδικά για όσα μου είπες — πάτα το κουμπί παρακάτω για να το δεις!',
    ));
    _chatEntries.add(ChatEntry(isUser: false, text: '', faultId: f.id));
    _tabIndex = 1;
    notifyListeners();
  }

  void _enqueueLearningDraft(String rawText, RepairIssue issue, DiagnosisFault fault) {
    final normalizedQuery = DiagnosisMatcher.normalizeGreek(rawText);
    final alreadyExists = _learningQueue.any(
      (item) =>
          item.id == issue.id ||
          DiagnosisMatcher.normalizeGreek(item.userQuery) == normalizedQuery,
    );
    if (alreadyExists) return;

    final item = PendingLearningItem(
      id: issue.id,
      userQuery: rawText.trim(),
      createdTitle: issue.title,
      categoryId: issue.categoryId,
      isHighRisk: fault.isHighRisk,
      status: 'private_draft',
      createdAt: DateTime.now(),
    );
    _learningQueue.insert(0, item);

    if (LearningQueueService.hasLiveEndpoint) {
      LearningQueueService.submitDraft(item);
    }
  }

  void _recordDiagnosis(RepairIssue issue, DiagnosisFault fault) {
    final cat = RepairCatalog.categoryById(issue.categoryId);
    _history.removeWhere((h) => h.issueId == issue.id && h.faultId == fault.id);
    _history.insert(
      0,
      DiagnosisRecord(
        categoryName: cat.name,
        issueTitle: issue.title,
        faultTitle: fault.title,
        issueId: issue.id,
        faultId: fault.id,
        certainty: fault.certainty,
        isSafetyOnly: fault.isSafetyOnly,
        createdAt: DateTime.now(),
      ),
    );
    if (_history.length > 8) _history.removeLast();
  }
}
