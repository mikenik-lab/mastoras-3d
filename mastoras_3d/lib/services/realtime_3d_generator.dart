import 'package:material_ui/material_ui.dart';
import '../models/repair_models.dart';
import 'diagnosis_matcher.dart';

/// Clean data blueprint for dynamic 3D generation.
/// Designed to map 1:1 with a future live AI API JSON response.
class Realtime3DBlueprint {
  final String id;
  final String title;
  final String summary;
  final String categoryId;
  final String proType;
  final String warmIntro;
  final String description;
  final int certainty;
  final bool isHighRisk;
  final bool isUncertain;
  final String difficulty;
  final String timeEstimate;
  final String costEstimate;
  final List<String> possibleCauses;
  final List<String> tools;
  final List<String> steps;
  final String safetyNote;
  final EffectMode effectMode;
  final List<double> effectOrigin;
  final List<String> focusPartIds;
  final List<String> lookPartIds;
  final List<DynamicPartSpec> parts;

  const Realtime3DBlueprint({
    required this.id,
    required this.title,
    required this.summary,
    required this.categoryId,
    required this.proType,
    required this.warmIntro,
    required this.description,
    required this.certainty,
    required this.isHighRisk,
    required this.isUncertain,
    required this.difficulty,
    required this.timeEstimate,
    required this.costEstimate,
    required this.possibleCauses,
    required this.tools,
    required this.steps,
    required this.safetyNote,
    required this.effectMode,
    required this.effectOrigin,
    required this.focusPartIds,
    this.lookPartIds = const [],
    required this.parts,
  });

  factory Realtime3DBlueprint.fromJson(Map<String, dynamic> json) {
    final rawParts = json['parts'];
    final partsList = <DynamicPartSpec>[];
    if (rawParts is List) {
      for (final p in rawParts) {
        if (p is Map<String, dynamic>) {
          partsList.add(DynamicPartSpec.fromJson(p));
        } else if (p is Map) {
          partsList.add(DynamicPartSpec.fromJson(Map<String, dynamic>.from(p)));
        }
      }
    }

    final effectStr = (json['effectMode'] ?? 'none').toString();
    final effectMode = EffectMode.values.firstWhere(
      (e) => e.name == effectStr,
      orElse: () => EffectMode.none,
    );

    List<String> strList(dynamic raw, List<String> fallback) {
      if (raw is List) {
        return raw.map((e) => e.toString()).toList();
      }
      return fallback;
    }

    final rawOrigin = json['effectOrigin'];
    final origin = (rawOrigin is List && rawOrigin.length >= 3)
        ? [
            (rawOrigin[0] as num).toDouble(),
            (rawOrigin[1] as num).toDouble(),
            (rawOrigin[2] as num).toDouble(),
          ]
        : const [0.0, 0.0, 0.0];

    return Realtime3DBlueprint(
      id: (json['id'] ?? 'dyn_${DateTime.now().millisecondsSinceEpoch}').toString(),
      title: (json['title'] ?? 'Προσαρμοσμένη διάγνωση 3D').toString(),
      summary: (json['summary'] ?? 'Δυναμικό 3D σχήμα που συντέθηκε ζωντανά από την περιγραφή σου.').toString(),
      categoryId: (json['categoryId'] ?? 'home_general').toString(),
      proType: (json['proType'] ?? 'Τεχνικός / Μάστορας').toString(),
      warmIntro: (json['warmIntro'] ??
              'Μην αγχώνεσαι — πάμε να το δούμε μαζί, βήμα-βήμα και με ασφάλεια.')
          .toString(),
      description: (json['description'] ?? 'Έφτιαξα ένα ενδεικτικό 3D σχήμα για να εντοπίσεις εύκολα τα βασικά σημεία.').toString(),
      certainty: (json['certainty'] is num) ? (json['certainty'] as num).toInt().clamp(0, 100) : 55,
      isHighRisk: json['isHighRisk'] == true,
      isUncertain: json['isUncertain'] == true,
      difficulty: (json['difficulty'] ?? 'Μέτρια').toString(),
      timeEstimate: (json['timeEstimate'] ?? '10–25 λεπτά').toString(),
      costEstimate: (json['costEstimate'] ?? 'Ενδεικτικά').toString(),
      possibleCauses: strList(json['possibleCauses'], const ['Χρειάζεται επιτόπιος έλεγχος']),
      tools: strList(json['tools'], const ['Φακός', 'Φωτογραφία για τεχνικό']),
      steps: strList(json['steps'], const ['Κράτησε απόσταση και τράβηξε μια καθαρή φωτογραφία.']),
      safetyNote: (json['safetyNote'] ?? 'Αν δεν νιώθεις σίγουρος, μην ανοίγεις τίποτα — καλύτερα να το δει τεχνικός.').toString(),
      effectMode: effectMode,
      effectOrigin: origin,
      focusPartIds: strList(json['focusPartIds'], partsList.isNotEmpty ? [partsList.first.id] : const []),
      lookPartIds: strList(json['lookPartIds'], const []),
      parts: partsList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'summary': summary,
      'categoryId': categoryId,
      'proType': proType,
      'warmIntro': warmIntro,
      'description': description,
      'certainty': certainty,
      'isHighRisk': isHighRisk,
      'isUncertain': isUncertain,
      'difficulty': difficulty,
      'timeEstimate': timeEstimate,
      'costEstimate': costEstimate,
      'possibleCauses': possibleCauses,
      'tools': tools,
      'steps': steps,
      'safetyNote': safetyNote,
      'effectMode': effectMode.name,
      'effectOrigin': effectOrigin,
      'focusPartIds': focusPartIds,
      'lookPartIds': lookPartIds,
      'parts': parts.map((p) => p.toJson()).toList(),
    };
  }
}

/// Extension point so a live AI HTTP API can be plugged in later without
/// changing the UI, viewer, or AppState contract.
abstract class Realtime3DBlueprintProvider {
  Future<Realtime3DBlueprint?> generateBlueprint(String userDescription);
}

class Realtime3DResult {
  final RepairIssue issue;
  final String faultId;
  final String warmReply;
  final Realtime3DBlueprint blueprint;

  const Realtime3DResult({
    required this.issue,
    required this.faultId,
    required this.warmReply,
    required this.blueprint,
  });
}

class Realtime3DGenerator {
  static const List<String> _highRiskGasKeywords = [
    'υγραεριο',
    'αεριο',
    'αερειο',
    'aerio',
    'γκαζ',
    'gazi',
    'φυσικο αερι',
    'μπουκαλα',
    'φιαλ',
    'λεβητ',
    'καυστηρ',
    'μονοξειδι',
    'διαρροη αεριου',
    'βενζιν',
    'πετρελαι',
    'καυσιμ',
    'ντιζελ',
    'lpg',
    'gas',
    'propane',
    'butane',
    'boiler',
  ];

  static const List<String> _highRiskFireKeywords = [
    'φωτι',
    'fotia',
    'καπν',
    'kapnos',
    'φλογ',
    'αναφλεξ',
    'εκρηξ',
    'πυρκαγ',
    'μυριζει καμενο',
    'καμεν',
    'λιωμεν',
    'σπινθηρ',
    'σπηνθιρ',
    'fire',
    'smoke',
    'burn',
    'flame',
    'spark',
  ];

  static const List<String> _highRiskElectricKeywords = [
    'ρευμ',
    'ρεβμα',
    'revma',
    'ηλεκτροπληξ',
    'βραχυκυκλ',
    'γυμνο καλωδ',
    'καλωδι',
    'ηλεκτρικ',
    'τριφασικ',
    'δεδδηε',
    'υψηλη τασ',
    '230v',
    '380v',
    'γειωση',
    'shock',
    'breaker',
  ];

  static const List<String> _highRiskBrakesKeywords = [
    'φρεν',
    'frena',
    'abs',
    'αεροσακ',
    'airbag',
    'τιμον',
    'κρεμαγιερ',
    'υγρα φρεν',
    'δισκοπλακ',
    'τακακ',
    'υβριδικ',
    'υπερθερμ',
    'brakes',
    'steering',
    'fuel',
  ];

  static const List<String> _highRiskRoofKeywords = [
    'στεγ',
    'stegi',
    'στεγει',
    'κεραμιδ',
    'ταρατσ',
    'καμιναδ',
    'υψος',
    'σκαλωσ',
    'αμιαντ',
    'μπαλκονι εξω',
    'roof',
    'height',
    'structural',
    'asbestos',
  ];

  /// Terms that represent specific objects NOT covered as dedicated catalog guides
  /// (so we should build a real-time 3D scene instead of loosely matching generic words like "στάζει").
  static const List<String> _outOfCatalogObjectHints = [
    'θερμοσιφ',
    'μποιλερ',
    'boiler',
    'πομολ',
    'λαβη',
    'χερουλι',
    'μπανιερ',
    'ντουζιερ',
    'αλυσιδα ποδηλατ',
    'ποδηλατ',
    'πεταλ',
    'ρολο',
    'παντζουρ',
    'ιμαντ',
    'μικροκυματ',
    'φουρνοσ μικροκυματ',
    'φουρνο',
    'απορροφητηρ',
    'τοστιερ',
    'καφετιερ',
    'μπλεντερ',
    'σκουπ',
    'σιδερ',
    'τηλεορασ',
    'ενυδρει',
    'τεντ',
    'γκαραζοπορτ',
    'παραθυρ',
    'κουφωμ',
    'υδρορρο',
    'αντλια θερμοτητ',
    'λεβητ',
    'καυστηρ',
    'καλοριφερ στον τοιχο',
  ];

  static int _seq = 0;

  /// Returns true when the text describes an urgent hazard (gas, fire, brakes, roof, etc.)
  /// that MUST always show a red safety card even if a catalog keyword like "μυρίζει" matches.
  static bool isEmergencyOverride(String rawText) {
    final norm = DiagnosisMatcher.normalizeGreek(rawText);
    if (_containsAny(norm, _highRiskGasKeywords)) return true;
    if (_containsAny(norm, _highRiskFireKeywords)) return true;
    if (_containsAny(norm, _highRiskBrakesKeywords)) return true;
    if (_containsAny(norm, _highRiskRoofKeywords)) return true;
    if (_containsAny(norm, const ['ηλεκτροπληξ', 'γυμνο καλωδ', 'τριφασικ', '230v', '380v', 'υψηλη τασ', 'βραχυκυκλ'])) return true;
    return false;
  }

  /// Returns true when the user clearly names an object/problem that deserves
  /// a bespoke dynamic 3D scene instead of a weak generic catalog hit.
  static bool prefersDynamicScene(String rawText) {
    final norm = DiagnosisMatcher.normalizeGreek(rawText);
    if (isEmergencyOverride(rawText)) return true;
    return _containsAny(norm, _outOfCatalogObjectHints);
  }

  /// Main entry point: takes any Greek description and synthesizes a live
  /// interactive `RepairIssue` (`SceneType.dynamic`) with 4–7 logical 3D parts.
  static Realtime3DResult generate(String rawDescription) {
    final cleaned = rawDescription.trim();
    final norm = DiagnosisMatcher.normalizeGreek(cleaned);
    final risk = _detectRisk(norm);
    final bp = _buildBlueprint(cleaned, norm, risk);
    return _toResult(bp);
  }

  /// Converts a JSON blueprint (e.g. from a future live AI API) into a `Realtime3DResult`.
  static Realtime3DResult generateFromJson(Map<String, dynamic> json) {
    final bp = Realtime3DBlueprint.fromJson(json);
    return _toResult(bp);
  }

  /// Converts a typed `Realtime3DBlueprint` into a playable `Realtime3DResult`.
  static Realtime3DResult issueFromBlueprint(Realtime3DBlueprint bp) {
    return _toResult(bp);
  }

  static _RiskInfo _detectRisk(String norm) {
    if (_containsAny(norm, _highRiskGasKeywords)) {
      return const _RiskInfo(
        level: SafetyLevel.high,
        reason: 'gas',
        proType: 'Τεχνικός Αερίου / Πυροσβεστική (199)',
        safetyNote:
            'Μην ανάψεις φώτα, διακόπτες, σπίρτα ή συσκευές. Άνοιξε αμέσως παράθυρα, κλείσε τη βάνα αερίου μόνο αν είναι ασφαλές, βγες έξω και κάλεσε 199 ή 112.',
      );
    }
    if (_containsAny(norm, _highRiskFireKeywords)) {
      return const _RiskInfo(
        level: SafetyLevel.high,
        reason: 'fire',
        proType: 'Πυροσβεστική (199) / Ηλεκτρολόγος',
        safetyNote:
            'Απομακρύνσου άμεσα αν υπάρχει καπνός ή φλόγα, ΠΟΤΕ νερό σε ηλεκτρική φωτιά, και κάλεσε 199 ή 112 (166 για τραυματισμό).',
      );
    }
    if (_containsAny(norm, _highRiskBrakesKeywords)) {
      return const _RiskInfo(
        level: SafetyLevel.high,
        reason: 'brakes',
        proType: 'Μηχανικός / Οδική Βοήθεια',
        safetyNote:
            'Μην οδηγήσεις το όχημα αν υποπτεύεσαι πρόβλημα στα φρένα, το τιμόνι ή υπερθέρμανση. Κάλεσε οδική βοήθεια (ή 112 σε επικίνδυνη ακινητοποίηση).',
      );
    }
    if (_containsAny(norm, _highRiskRoofKeywords)) {
      return const _RiskInfo(
        level: SafetyLevel.high,
        reason: 'roof',
        proType: 'Τεχνίτης Στέγης / Μονωτής',
        safetyNote:
            'Απόφυγε κάθε εργασία σε ύψος χωρίς εξοπλισμό ασφαλείας. Η πτώση είναι ο μεγαλύτερος κίνδυνος (σε ατύχημα κάλεσε 166 / 112).',
      );
    }
    if (_containsAny(norm, _highRiskElectricKeywords)) {
      return const _RiskInfo(
        level: SafetyLevel.high,
        reason: 'electric',
        proType: 'Αδειούχος Ηλεκτρολόγος',
        safetyNote:
            'Μην αγγίζεις εκτεθειμένα καλώδια ή εσωτερικά μέρη υπό τάση. Κλείσε τον γενικό διακόπτη μόνο με στεγνά χέρια (199/112 για φωτιά, 166 για ηλεκτροπληξία).',
      );
    }
    return const _RiskInfo(
      level: SafetyLevel.medium,
      reason: 'unknown',
      proType: 'Τεχνικός / Μάστορας',
      safetyNote:
          'Επειδή δεν βλέπω ακόμα το αντικείμενο από κοντά, δείχνω μόνο τα βασικά σημεία ελέγχου. Μην ζορίζεις ή σπας εξαρτήματα.',
    );
  }

  static Realtime3DBlueprint _buildBlueprint(String raw, String norm, _RiskInfo risk) {
    _seq++;
    final id = 'dyn_$_seq';
    final shortLabel = _shortTitle(raw);

    // 1. GAS / LPG EMERGENCY
    if (risk.reason == 'gas') {
      return Realtime3DBlueprint(
        id: id,
        title: 'Κίνδυνος Αερίου: $shortLabel',
        summary: 'Άμεσο πρωτόκολλο ασφαλείας και ενδεικτικό 3D διάγραμμα παροχής αερίου.',
        categoryId: 'appliances',
        proType: risk.proType,
        warmIntro:
            'Σταμάτα ό,τι κάνεις και πάρε μια ανάσα — η ασφάλειά σου έρχεται πάνω απ’ όλα. Δες τα κρίσιμα σημεία (χωρίς να αγγίξεις διακόπτες):',
        description:
            'Η μυρωδιά ή η διαρροή αερίου/υγραερίου θέλει άμεση προσοχή. Στο 3D βλέπεις τη βάνα διακοπής, τον σωλήνα παροχής και το σημείο σύνδεσης — μόνο για να ξέρεις πού βρίσκονται, όχι για να επισκευάσεις μόνος σου.',
        certainty: 96,
        isHighRisk: true,
        isUncertain: false,
        difficulty: 'Επικίνδυνο',
        timeEstimate: 'Άμεσα',
        costEstimate: 'Προτεραιότητα ασφάλειας',
        possibleCauses: const [
          'Χαλαρός σύνδεσμος ή φθαρμένο λάστιχο/φλάντζα παροχής',
          'Ανοιχτός διακόπτης ή εστία που έσβησε',
          'Πρόβλημα στον ρυθμιστή πίεσης υγραερίου',
        ],
        tools: const ['Μόνο φυσικός αερισμός', 'Τηλέφωνο (από έξω!)'],
        steps: const [
          'Μην πατήσεις ΚΑΝΕΝΑΝ διακόπτη φωτός και μην ανάψεις σπίρτα/αναπτήρα.',
          'Άνοιξε αμέσως πόρτες και παράθυρα για να αεριστεί ο χώρος.',
          'Αν είναι άμεσα προσβάσιμη και ασφαλής, κλείσε τη βάνα παροχής αερίου.',
          'Βγες έξω από τον χώρο και κάλεσε από εκεί τεχνικό αερίου ή το 199.',
        ],
        safetyNote: risk.safetyNote,
        effectMode: EffectMode.tireLeak,
        effectOrigin: const [22, 16, 8],
        focusPartIds: const ['valve', 'seal'],
        lookPartIds: const ['pipe', 'burner'],
        parts: const [
          DynamicPartSpec(
            id: 'body',
            name: 'Συσκευή / Εστία',
            role: 'Κύριο πλαίσιο συσκευής αερίου (προβολή τομής)',
            shape: DynamicPartShape.box,
            position: [0, -14, 0],
            size: [108, 42, 62],
            color: Color(0xFF475569),
            isShell: true,
          ),
          DynamicPartSpec(
            id: 'burner',
            name: 'Καυστήρας / Εστία',
            role: 'Σημείο καύσης — έλεγξε οπτικά από απόσταση αν είναι κλειστός',
            shape: DynamicPartShape.ring,
            position: [-14, 12, 0],
            size: [22, 7, 11],
            axis: DynamicPartAxis.y,
            color: Color(0xFF94A3B8),
          ),
          DynamicPartSpec(
            id: 'pipe',
            name: 'Σωλήνας παροχής',
            role: 'Γραμμή τροφοδοσίας αερίου προς τη συσκευή',
            shape: DynamicPartShape.pipe,
            position: [48, -14, -12],
            size: [7, 68, 7],
            axis: DynamicPartAxis.y,
            color: Color(0xFFF59E0B),
            animation: 'gas',
          ),
          DynamicPartSpec(
            id: 'seal',
            name: 'Σύνδεσμος / Φλάντζα',
            role: 'Σημείο υψηλής προσοχής για πιθανή διαρροή',
            shape: DynamicPartShape.ring,
            position: [24, 10, 6],
            size: [13, 6, 6],
            axis: DynamicPartAxis.x,
            color: Color(0xFFEF4444),
            animation: 'pulse',
          ),
          DynamicPartSpec(
            id: 'valve',
            name: 'Βάνα διακοπής',
            role: 'Κεντρικό σημείο κλεισίματος παροχής αερίου',
            shape: DynamicPartShape.cylinder,
            position: [48, 22, -12],
            size: [12, 14, 12],
            axis: DynamicPartAxis.z,
            color: Color(0xFFDC2626),
          ),
          DynamicPartSpec(
            id: 'sensor',
            name: 'Σημείο οσμής / Ειδοποίησης',
            role: 'Περιοχή που απαιτεί άμεσο αερισμό και εκκένωση',
            shape: DynamicPartShape.sphere,
            position: [22, 24, 8],
            size: [7, 7, 7],
            color: Color(0xFFF97316),
            animation: 'gas',
          ),
        ],
      );
    }

    // 1b. FIRE / SMOKE EMERGENCY (NO photo request, immediate evacuation & 199/112/166)
    if (risk.reason == 'fire') {
      return Realtime3DBlueprint(
        id: id,
        title: 'Κίνδυνος Φωτιάς / Καπνού: $shortLabel',
        summary: 'Άμεσο πρωτόκολλο απομάκρυνσης — μην πλησιάζεις και κάλεσε 199 / 112.',
        categoryId: 'electrical',
        proType: 'Πυροσβεστική (199) / 112',
        warmIntro:
            'Σταμάτα αμέσως ό,τι κάνεις και απομακρύνσου! Η ζωή σου έχει απόλυτη προτεραιότητα — μην πλησιάσεις τη φωτιά ή τον καπνό.',
        description:
            'Ο καπνός, η μυρωδιά καμένου, οι σπινθήρες ή η φλόγα αποτελούν άμεσο κίνδυνο πυρκαγιάς και αναθυμιάσεων. Το σχήμα δείχνει μόνο μια ενδεικτική ζώνη κινδύνου — ΜΗΝ επιχειρήσεις έλεγχο ή επισκευή.',
        certainty: 96,
        isHighRisk: true,
        isUncertain: false,
        difficulty: 'Κίνδυνος πυρκαγιάς',
        timeEstimate: 'Άμεσα',
        costEstimate: 'Προτεραιότητα ζωής',
        possibleCauses: const [
          'Υπερθέρμανση, βραχυκύκλωμα ή ανάφλεξη υλικού',
          'Επικίνδυνος καπνός / αναθυμιάσεις',
        ],
        tools: const ['Τηλέφωνο (από ασφαλές σημείο έξω)'],
        steps: const [
          'Απομακρύνσου αμέσως από τον χώρο (χαμηλά αν υπάρχει καπνός) και ειδοποίησε όσους βρίσκονται κοντά.',
          'Κάλεσε ΑΜΕΣΑ το 199 (Πυροσβεστική) ή το 112 (και το 166 αν υπάρχει τραυματισμός ή αναθυμιάσεις).',
          'ΠΟΤΕ μην ρίξεις νερό σε ηλεκτρική φωτιά ή σε συσκευή υπό τάση!',
          'Κάλεσε αδειούχο τεχνικό ΜΟΝΟ αφού σβήσει και ελεγχθεί πλήρως ο κίνδυνος από την Πυροσβεστική.',
        ],
        safetyNote:
            'Απομακρύνσου αμέσως! Κάλεσε 199 / 112 (166 για τραυματισμό/αναθυμιάσεις). ΠΟΤΕ νερό σε ηλεκτρική φωτιά!',
        effectMode: EffectMode.none,
        effectOrigin: const [0, 12, 0],
        focusPartIds: const ['hazard_zone'],
        lookPartIds: const ['safe_perimeter'],
        parts: const [
          DynamicPartSpec(
            id: 'hazard_zone',
            name: 'Ζώνη κινδύνου (Μην πλησιάζεις)',
            role: 'Απομακρύνσου άμεσα — κάλεσε 199 / 112 από ασφαλές σημείο',
            shape: DynamicPartShape.box,
            position: [0, 0, 0],
            size: [84, 58, 48],
            color: Color(0xFFDC2626),
            alpha: 0.72,
            isShell: true,
            animation: 'pulse',
          ),
          DynamicPartSpec(
            id: 'safe_perimeter',
            name: 'Περίμετρος ασφαλείας',
            role: 'Κράτησε απόσταση — μην αγγίζεις και μην ρίχνεις νερό',
            shape: DynamicPartShape.ring,
            position: [0, -26, 0],
            size: [62, 6, 48],
            axis: DynamicPartAxis.y,
            color: Color(0xFFF59E0B),
          ),
          DynamicPartSpec(
            id: 'alert_beacon',
            name: 'Ένδειξη εκκένωσης',
            role: 'Βγες έξω και κάλεσε 199 / 112 (166 σε τραυματισμό)',
            shape: DynamicPartShape.sphere,
            position: [0, 38, 0],
            size: [10, 10, 10],
            color: Color(0xFFEF4444),
            animation: 'pulse',
          ),
          DynamicPartSpec(
            id: 'floor_ref',
            name: 'Επιφάνεια στήριξης',
            role: 'Απλό περίγραμμα χώρου χωρίς εσωτερικά εξαρτήματα',
            shape: DynamicPartShape.box,
            position: [0, -32, 0],
            size: [110, 4, 74],
            color: Color(0xFF475569),
          ),
        ],
      );
    }

    // 1c. FAIL-SAFE HIGH-RISK GUARD (electric, brakes, roof) — runs BEFORE all object templates
    // so mixed descriptions (e.g. "ρεύμα στη μπανιέρα", "φρένα και αλυσίδα ποδηλάτου") NEVER bypass red card.
    if (risk.level == SafetyLevel.high) {
      final isElectric = risk.reason == 'electric';
      final isBrakes = risk.reason == 'brakes';
      final isRoof = risk.reason == 'roof';
      final catId = isBrakes ? 'automotive' : (isRoof ? 'home_general' : 'electrical');
      final effect = isElectric ? EffectMode.electricTrip : EffectMode.none;

      return Realtime3DBlueprint(
        id: id,
        title: 'Πρώτα η ασφάλεια: $shortLabel',
        summary: 'Εντοπίστηκε ένδειξη υψηλού κινδύνου (${_reasonLabel(risk.reason)}) — μόνο ασφαλής απομάκρυνση & ειδικός.',
        categoryId: catId,
        proType: risk.proType,
        warmIntro:
            'Περίμενε λίγο — προέχει η ασφάλειά σου! Επειδή αναφέρεις ${_reasonLabel(risk.reason)}, δεν προτείνουμε καμία επέμβαση μόνος σου.',
        description:
            'Δείχνουμε μόνο ένα απλό εξωτερικό περίγραμμα ζώνης κινδύνου (χωρίς εσωτερικά εξαρτήματα, εργαλεία ή βήματα αποσυναρμολόγησης). Κράτησε απόσταση και κάλεσε τον κατάλληλο αδειούχο ειδικό.',
        certainty: 90,
        isHighRisk: true,
        isUncertain: false,
        difficulty: 'Υψηλός κίνδυνος',
        timeEstimate: 'Άμεσα ειδικός',
        costEstimate: 'Προτεραιότητα ασφάλειας',
        possibleCauses: [
          'Πρόβλημα αυξημένης επικινδυνότητας (${_reasonLabel(risk.reason)})',
          'Απαιτείται επιτόπιος έλεγχος από αδειούχο επαγγελματία',
        ],
        tools: const ['Τηλέφωνο (από ασφαλές σημείο)'],
        steps: isElectric
            ? const [
                'Μην αγγίζεις τη συσκευή, νερά ή μεταλλικά μέρη όσο υπάρχει πιθανότητα τάσης.',
                'Κλείσε τον γενικό διακόπτη στον πίνακα ΜΟΝΟ αν είναι στεγνό και απολύτως ασφαλές.',
                'Κάλεσε αδειούχο ηλεκτρολόγο (166 σε ηλεκτροπληξία, 199/112 αν υπάρχει καπνός ή φλόγα).',
              ]
            : isBrakes
                ? const [
                    'Μην οδηγήσεις το όχημα αν υπάρχει υποψία προβλήματος σε φρένα, τιμόνι ή υπερθέρμανση.',
                    'Ακινητοποίησε με ασφάλεια (αλάρμ, ανακλαστικό γιλέκο, τρίγωνο) και μείνε εκτός δρόμου.',
                    'Κάλεσε οδική βοήθεια / μηχανικό (ή 112 σε επικίνδυνη ακινητοποίηση στον δρόμο).',
                  ]
                : const [
                    'Μην ανεβαίνεις σε στέγη, ταράτσα, μπαλκόνι ή ύψος χωρίς επαγγελματικό εξοπλισμό.',
                    'Απομάκρυνε άτομα από τον χώρο κάτω από το σημείο αν υπάρχει κίνδυνος πτώσης αντικειμένων.',
                    'Κάλεσε αδειούχο τεχνίτη (166 / 112 σε περίπτωση ατυχήματος).',
                  ],
        safetyNote: risk.safetyNote,
        effectMode: effect,
        effectOrigin: const [0, 10, 0],
        focusPartIds: const ['hazard_zone'],
        lookPartIds: const ['safe_perimeter'],
        parts: [
          DynamicPartSpec(
            id: 'hazard_zone',
            name: 'Ζώνη κινδύνου',
            role: 'Απλό εξωτερικό περίγραμμα — μην ανοίξεις ή πειράξεις τίποτα εδώ',
            shape: DynamicPartShape.box,
            position: const [0, 0, 0],
            size: const [86, 56, 48],
            color: const Color(0xFFDC2626),
            alpha: 0.68,
            isShell: true,
            animation: isElectric ? 'electric' : 'pulse',
          ),
          const DynamicPartSpec(
            id: 'safe_perimeter',
            name: 'Όριο ασφαλείας',
            role: 'Κράτησε ασφαλή απόσταση μέχρι να έρθει ειδικός',
            shape: DynamicPartShape.ring,
            position: [0, -24, 0],
            size: [60, 6, 46],
            axis: DynamicPartAxis.y,
            color: Color(0xFFF59E0B),
          ),
          const DynamicPartSpec(
            id: 'alert_beacon',
            name: 'Σήμανση προσοχής',
            role: 'Απαιτείται αδειούχος τεχνικός — όχι DIY',
            shape: DynamicPartShape.sphere,
            position: [0, 36, 0],
            size: [9, 9, 9],
            color: Color(0xFFEF4444),
            animation: 'pulse',
          ),
          const DynamicPartSpec(
            id: 'base_ref',
            name: 'Πλαίσιο αναφοράς',
            role: 'Ενδεικτική επιφάνεια χωρίς εσωτερικά εξαρτήματα',
            shape: DynamicPartShape.box,
            position: [0, -30, 0],
            size: [108, 4, 72],
            color: Color(0xFF475569),
          ),
        ],
      );
    }

    // 2. WATER HEATER (Θερμοσίφωνας)
    if (_containsAny(norm, const ['θερμοσιφ', 'μποιλερ', 'boiler'])) {
      final isElectric = risk.reason == 'electric';
      final hasLeak = _containsAny(norm, const ['σταζ', 'διαρρο', 'νερ', 'τρεχ']);
      return Realtime3DBlueprint(
        id: id,
        title: 'Θερμοσίφωνας: $shortLabel',
        summary: 'Ζωντανό 3D σχήμα θερμοσίφωνα με σωλήνες, βαλβίδα ασφαλείας και θερμοστάτη.',
        categoryId: isElectric ? 'electrical' : 'plumbing',
        proType: isElectric ? 'Ηλεκτρολόγος' : 'Υδραυλικός',
        warmIntro:
            'Μην αγχώνεσαι — ο θερμοσίφωνας έχει λίγα και ξεκάθαρα μέρη. Πάμε να τα δούμε μαζί με ασφάλεια (κλείσε πρώτα ρεύμα & παροχή!).',
        description: isElectric
            ? 'Επειδή αναφέρεται ρεύμα στον θερμοσίφωνα, ενεργοποιήθηκε η κόκκινη κάρτα ασφαλείας. Μην ανοίξεις το καπάκι όσο έχει τάση.'
            : 'Συνήθως το στάξιμο στον θερμοσίφωνα ξεκινά από τη βαλβίδα ασφαλείας, τον σύνδεσμο σωλήνα ή τη φλάντζα της αντίστασης. Δες τα σημεία στο 3D.',
        certainty: isElectric ? 88 : 66,
        isHighRisk: isElectric,
        isUncertain: !isElectric,
        difficulty: isElectric ? 'Υψηλός κίνδυνος' : 'Μέτρια / Προσοχή',
        timeEstimate: '10–20 λεπτά έλεγχος',
        costEstimate: '20€ – 90€',
        possibleCauses: const [
          'Αυξημένη πίεση που κάνει τη βαλβίδα ασφαλείας να δακρύζει',
          'Φθαρμένη φλάντζα ή σύνδεσμος στους σωλήνες',
          'Θέμα στον θερμοστάτη ή την αντίσταση (χρειάζεται τεχνικός)',
        ],
        tools: const ['Πετσέτα / Κουβάς', 'Φακός', 'Φωτογραφία για τεχνικό'],
        steps: const [
          'Κατέβασε την ασφάλεια του θερμοσίφωνα από τον ηλεκτρικό πίνακα.',
          'Βάλε έναν κουβά κάτω από το σημείο που στάζει για να προστατέψεις τον χώρο.',
          'Κοίτα χωρίς να λύσεις τίποτα αν η σταγόνα έρχεται από τη βαλβίδα ή το κάτω καπάκι.',
          'Τράβηξε μια καθαρή φωτογραφία και στείλε τη στον υδραυλικό ή ηλεκτρολόγο.',
        ],
        safetyNote: risk.safetyNote,
        effectMode: isElectric ? EffectMode.electricTrip : (hasLeak ? EffectMode.hoseDrip : EffectMode.slowTrickle),
        effectOrigin: const [24, -42, 4],
        focusPartIds: isElectric ? const ['thermostat', 'cable'] : const ['safety_valve', 'seal'],
        lookPartIds: const ['hot_pipe', 'cold_pipe'],
        parts: const [
          DynamicPartSpec(
            id: 'tank',
            name: 'Κύριο δοχείο',
            role: 'Μονωμένο σώμα νερού θερμοσίφωνα (διαφανές σε Τομή)',
            shape: DynamicPartShape.cylinder,
            position: [0, 8, 0],
            size: [36, 92, 36],
            axis: DynamicPartAxis.y,
            color: Color(0xFFE2E8F0),
            isShell: true,
          ),
          DynamicPartSpec(
            id: 'cold_pipe',
            name: 'Σωλήνας κρύου',
            role: 'Είσοδος κρύου νερού (μπλε)',
            shape: DynamicPartShape.pipe,
            position: [22, -52, 0],
            size: [5.5, 36, 5.5],
            axis: DynamicPartAxis.y,
            color: Color(0xFF3B82F6),
            animation: 'water',
          ),
          DynamicPartSpec(
            id: 'hot_pipe',
            name: 'Σωλήνας ζεστού',
            role: 'Έξοδος ζεστού νερού (κόκκινο)',
            shape: DynamicPartShape.pipe,
            position: [-22, -52, 0],
            size: [5.5, 36, 5.5],
            axis: DynamicPartAxis.y,
            color: Color(0xFFEF4444),
            animation: 'water',
          ),
          DynamicPartSpec(
            id: 'safety_valve',
            name: 'Βαλβίδα ασφαλείας',
            role: 'Εκτονώνει την υπερβολική πίεση — συχνό σημείο σταξίματος',
            shape: DynamicPartShape.cylinder,
            position: [26, -42, 6],
            size: [9, 12, 9],
            axis: DynamicPartAxis.x,
            color: Color(0xFFD6AC44),
            animation: 'drip',
          ),
          DynamicPartSpec(
            id: 'seal',
            name: 'Φλάντζα βάσης',
            role: 'Σφραγίζει το κάτω μέρος της αντίστασης',
            shape: DynamicPartShape.ring,
            position: [0, -34, 0],
            size: [20, 6, 12],
            axis: DynamicPartAxis.y,
            color: Color(0xFF1F2937),
          ),
          DynamicPartSpec(
            id: 'thermostat',
            name: 'Θερμοστάτης / Καπάκι',
            role: 'Ηλεκτρικός έλεγχος θερμοκρασίας — μην ανοίξεις με ρεύμα',
            shape: DynamicPartShape.box,
            position: [0, -40, 14],
            size: [22, 12, 14],
            color: Color(0xFFF59E0B),
          ),
          DynamicPartSpec(
            id: 'cable',
            name: 'Καλώδιο ρεύματος',
            role: 'Τροφοδοσία 230V — προσοχή μόνο με κλειστή ασφάλεια',
            shape: DynamicPartShape.pipe,
            position: [-30, -46, 14],
            size: [3.8, 32, 3.8],
            axis: DynamicPartAxis.x,
            color: Color(0xFF334155),
          ),
        ],
      );
    }

    // 3. DOOR HANDLE / KNOB (Πόμολο)
    if (_containsAny(norm, const ['πομολ', 'λαβη', 'χερουλι'])) {
      return Realtime3DBlueprint(
        id: id,
        title: 'Πόμολο / Λαβή: $shortLabel',
        summary: 'Ζωντανό 3D σχήμα πόμολου με ροζέτα, τετράγωνο άξονα, σφαίρα και βίδα σύσφιξης.',
        categoryId: 'home_general',
        proType: 'Κλειδαράς / Μάστορας',
        warmIntro:
            'Μην αγχώνεσαι — το πόμολο που έσπασε ή χαλάρωσε είναι πολύ συνηθισμένο. Πάμε να δούμε μαζί ποιο κομμάτι χρειάζεται προσοχή!',
        description:
            'Στις περισσότερες περιπτώσεις φταίει η μικρή βίδα σύσφιξης (allen), ο εσωτερικός άξονας ή η ροζέτα που έχει ξεβιδωθεί. Έφτιαξα το 3D σχήμα για να τα εντοπίσεις αμέσως.',
        certainty: 68,
        isHighRisk: false,
        isUncertain: true,
        difficulty: 'Εύκολη / Προσοχή',
        timeEstimate: '10–20 λεπτά',
        costEstimate: '8€ – 30€',
        possibleCauses: const [
          'Χαλαρωμένη ή σπασμένη βίδα σύσφιξης (allen) κάτω από τη λαβή',
          'Φθαρμένο ελατήριο επαναφοράς μέσα στη ροζέτα',
          'Σπασμένος άξονας ή ρωγμή στη λαβή',
        ],
        tools: const ['Κατσαβίδι σταυρός', 'Κλειδί Allen', 'Φακός'],
        steps: const [
          'Πρόσεξε να μην κλειδωθείς έξω από το δωμάτιο όσο το ελέγχεις.',
          'Έλεγξε αν η ροζέτα και η μικρή βίδα στο πλάι/κάτω είναι απλώς χαλαρές.',
          'Αν το κομμάτι έχει σπάσει καθαρά, βγάλε φωτογραφία με χάρακα δίπλα για σωστό ανταλλακτικό.',
          'Αν κολλάει και η γλώσσα της κλειδαριάς, καλύτερα να το δει κλειδαράς.',
        ],
        safetyNote: 'Πρόσεξε τυχόν κοφτερές ακμές αν έχει σπάσει μεταλλικό ή πλαστικό πόμολο.',
        effectMode: EffectMode.none,
        effectOrigin: const [18, 0, 26],
        focusPartIds: const ['handle', 'set_screw'],
        lookPartIds: const ['spindle', 'rosette'],
        parts: const [
          DynamicPartSpec(
            id: 'door_leaf',
            name: 'Πάνελ πόρτας',
            role: 'Η επιφάνεια στήριξης της κλειδαριάς (διαφανής σε Τομή)',
            shape: DynamicPartShape.box,
            position: [0, 0, -24],
            size: [110, 118, 16],
            color: Color(0xFF94A3B8),
            isShell: true,
          ),
          DynamicPartSpec(
            id: 'rosette',
            name: 'Ροζέτα / Βάση',
            role: 'Καλύπτει τη βίδα στήριξης και το ελατήριο επαναφοράς',
            shape: DynamicPartShape.ring,
            position: [-14, 0, -10],
            size: [22, 8, 11],
            axis: DynamicPartAxis.z,
            color: Color(0xFFCBD5E1),
          ),
          DynamicPartSpec(
            id: 'spindle',
            name: 'Τετράγωνος άξονας',
            role: 'Συνδέει τις δύο πλευρές και γυρίζει τη γλώσσα',
            shape: DynamicPartShape.pipe,
            position: [-14, 0, 8],
            size: [6.5, 42, 6.5],
            axis: DynamicPartAxis.z,
            color: Color(0xFF475569),
          ),
          DynamicPartSpec(
            id: 'handle',
            name: 'Λαβή πόμολου',
            role: 'Το μέρος που πιάνεις — συχνό σημείο θραύσης',
            shape: DynamicPartShape.pipe,
            position: [18, 0, 28],
            size: [7.5, 62, 7.5],
            axis: DynamicPartAxis.x,
            color: Color(0xFFD6AC44),
            animation: 'pulse',
          ),
          DynamicPartSpec(
            id: 'knob_tip',
            name: 'Κεφαλή / Άκρη',
            role: 'Τελικό σφαιρικό σώμα για άνετο κράτημα',
            shape: DynamicPartShape.sphere,
            position: [48, 0, 28],
            size: [12, 12, 12],
            color: Color(0xFFEAB308),
          ),
          DynamicPartSpec(
            id: 'set_screw',
            name: 'Βίδα σύσφιξης (Allen)',
            role: 'Κρατάει τη λαβή σφιγμένη πάνω στον άξονα',
            shape: DynamicPartShape.cylinder,
            position: [-8, -11, 24],
            size: [4.2, 10, 4.2],
            axis: DynamicPartAxis.y,
            color: Color(0xFFEF4444),
          ),
        ],
      );
    }

    // 4. BATHTUB / SHOWER SIPHON (Σιφόνι μπανιέρας)
    if (_containsAny(norm, const ['μπανιερ', 'ντουζιερ'])) {
      return Realtime3DBlueprint(
        id: id,
        title: 'Σιφόνι μπανιέρας: $shortLabel',
        summary: 'Ζωντανό 3D σχήμα απορροής μπανιέρας με σχάρα, σωλήνα, παγίδα και φλάντζα.',
        categoryId: 'plumbing',
        proType: 'Υδραυλικός',
        warmIntro:
            'Μην αγχώνεσαι — το βουλωμένο σιφόνι μπανιέρας συμβαίνει σε όλους! Πάμε να δούμε τα σημεία που μαζεύουν συνήθως υπολείμματα.',
        description:
            'Συνήθως το νερό μένει επειδή έχουν πιαστεί τρίχες/σαπούνια στη σχάρα ή μέσα στην καμπύλη της παγίδας. Δες το διάγραμμα σε Τομή.',
        certainty: 70,
        isHighRisk: false,
        isUncertain: true,
        difficulty: 'Εύκολη / Προσοχή',
        timeEstimate: '15–30 λεπτά',
        costEstimate: '0€ – 45€',
        possibleCauses: const [
          'Συσσώρευση τριχών και σαπουνιού κάτω από τη σχάρα',
          'Φράξιμο στο καμπύλο τμήμα (παγίδα νερού)',
          'Χαλαρή φλάντζα κάτω από την μπανιέρα (αν στάζει χαμηλά)',
        ],
        tools: const ['Γάντια', 'Βεντούζα', 'Φακός'],
        steps: const [
          'Φόρεσε γάντια και καθάρισε ό,τι φαίνεται εύκολα στην επιφάνεια της σχάρας.',
          'Μην ρίχνεις ισχυρά χημικά αν σκοπεύεις να βάλεις βεντούζα ή να καλέσεις τεχνικό.',
          'Αν το νερό δεν φεύγει καθόλου ή μυρίζει έντονα, καλύτερα να το δει υδραυλικός με σπιράλ.',
        ],
        safetyNote: 'Μην αναμειγνύεις ποτέ διαφορετικά αποφρακτικά χημικά — βγάζουν επικίνδυνους ατμούς.',
        effectMode: EffectMode.slowTrickle,
        effectOrigin: const [-22, 16, 0],
        focusPartIds: const ['grate', 'trap'],
        lookPartIds: const ['gasket', 'drain_pipe'],
        parts: const [
          DynamicPartSpec(
            id: 'tub_base',
            name: 'Βάση μπανιέρας',
            role: 'Κάτω επιφάνεια μπανιέρας (διαφανής σε Τομή)',
            shape: DynamicPartShape.box,
            position: [0, 26, 0],
            size: [118, 12, 64],
            color: Color(0xFFE2E8F0),
            isShell: true,
          ),
          DynamicPartSpec(
            id: 'grate',
            name: 'Σχάρα / Τάπα',
            role: 'Εδώ πιάνονται συνήθως τρίχες και υπολείμματα',
            shape: DynamicPartShape.ring,
            position: [-22, 32, 0],
            size: [18, 6, 8],
            axis: DynamicPartAxis.y,
            color: Color(0xFF94A3B8),
            animation: 'pulse',
          ),
          DynamicPartSpec(
            id: 'down_pipe',
            name: 'Κάθετος σωλήνας',
            role: 'Οδηγεί το νερό από τη σχάρα προς την παγίδα',
            shape: DynamicPartShape.pipe,
            position: [-22, 2, 0],
            size: [9, 54, 9],
            axis: DynamicPartAxis.y,
            color: Color(0xFFCBD5E1),
            animation: 'water',
          ),
          DynamicPartSpec(
            id: 'trap',
            name: 'Παγίδα σιφονιού',
            role: 'Κρατάει νερό για να μην περνούν μυρωδιές — συχνό σημείο φραγής',
            shape: DynamicPartShape.cylinder,
            position: [4, -26, 0],
            size: [22, 26, 22],
            axis: DynamicPartAxis.y,
            color: Color(0xFF38BDF8),
          ),
          DynamicPartSpec(
            id: 'gasket',
            name: 'Λαστιχένια φλάντζα',
            role: 'Στεγανοποιεί την ένωση κάτω από την μπανιέρα',
            shape: DynamicPartShape.ring,
            position: [-22, 18, 0],
            size: [14, 5, 8],
            axis: DynamicPartAxis.y,
            color: Color(0xFF1F2937),
          ),
          DynamicPartSpec(
            id: 'drain_pipe',
            name: 'Σωλήνας αποχέτευσης',
            role: 'Απομακρύνει το νερό προς τον τοίχο',
            shape: DynamicPartShape.pipe,
            position: [42, -22, 0],
            size: [8.5, 62, 8.5],
            axis: DynamicPartAxis.x,
            color: Color(0xFF94A3B8),
            animation: 'water',
          ),
        ],
      );
    }

    // 5. BICYCLE CHAIN (Αλυσίδα ποδηλάτου)
    if (_containsAny(norm, const ['ποδηλατ', 'πεταλ', 'σαζμαν', 'γραναζ', 'bike']) &&
        !_containsAny(norm, const ['χιον', 'αυτοκιν', 'αμαξ', 'κουβερτ', 'τροχ'])) {
      return Realtime3DBlueprint(
        id: id,
        title: 'Αλυσίδα ποδηλάτου: $shortLabel',
        summary: 'Ζωντανό 3D σχήμα μετάδοσης ποδηλάτου με γρανάζια, αλυσίδα, σασμάν και πείρο.',
        categoryId: 'home_general',
        proType: 'Ποδηλατάς / Τεχνικός',
        warmIntro:
            'Μην αγχώνεσαι — αν πέσει ή μαγκώσει η αλυσίδα, συνήθως λύνεται γρήγορα. Πάμε να δούμε μαζί τα βασικά σημεία!',
        description:
            'Στο 3D βλέπεις τα δύο γρανάζια, την αλυσίδα και τον τεντωτήρα (σασμάν). Μπορείς να ελέγξεις οπτικά πού έχει βγει ή σφηνώσει.',
        certainty: 72,
        isHighRisk: false,
        isUncertain: true,
        difficulty: 'Εύκολη',
        timeEstimate: '5–15 λεπτά',
        costEstimate: '0€ – 25€',
        possibleCauses: const [
          'Έπεσε η αλυσίδα από το μπροστινό ή πίσω γρανάζι',
          'Χαλαρή τάνυση ή ξερός σύνδεσμος που χρειάζεται λίπανση',
          'Μικρή ρύθμιση στο πίσω σασμάν',
        ],
        tools: const ['Γάντια', 'Πανί', 'Λιπαντικό αλυσίδας'],
        steps: const [
          'Γύρισε το ποδήλατο σταθερά ή στήριξέ το στον τοίχο για να μην πέσει.',
          'Φόρεσε γάντια και κοίτα σε ποιο γρανάζι έχει βγει η αλυσίδα.',
          'Μην ζορίσεις τα πετάλια αν έχει σφηνώσει ανάμεσα στα γρανάζια.',
          'Αν υπάρχει στραβό δόντι ή σπασμένος κρίκος, καλύτερα να τη δει ποδηλατάς.',
        ],
        safetyNote: 'Πρόσεξε τα δάχτυλά σου ανάμεσα στα γρανάζια και την αλυσίδα.',
        effectMode: EffectMode.none,
        effectOrigin: const [0, 14, 0],
        focusPartIds: const ['chain_top', 'tensioner'],
        lookPartIds: const ['front_ring', 'rear_cog'],
        parts: const [
          DynamicPartSpec(
            id: 'frame',
            name: 'Τμήμα πλαισίου',
            role: 'Βασικός σωλήνας στήριξης (διαφανής σε Τομή)',
            shape: DynamicPartShape.pipe,
            position: [0, 4, -14],
            size: [6, 108, 6],
            axis: DynamicPartAxis.x,
            color: Color(0xFF334155),
            isShell: true,
          ),
          DynamicPartSpec(
            id: 'front_ring',
            name: 'Μπροστινό γρανάζι',
            role: 'Δισκοβραχίονας πεταλιών',
            shape: DynamicPartShape.ring,
            position: [38, 4, 0],
            size: [28, 7, 18],
            axis: DynamicPartAxis.z,
            color: Color(0xFFCBD5E1),
          ),
          DynamicPartSpec(
            id: 'rear_cog',
            name: 'Πίσω γρανάζι',
            role: 'Κασέτα πίσω τροχού',
            shape: DynamicPartShape.ring,
            position: [-42, 6, 0],
            size: [18, 8, 9],
            axis: DynamicPartAxis.z,
            color: Color(0xFF94A3B8),
          ),
          DynamicPartSpec(
            id: 'chain_top',
            name: 'Πάνω τμήμα αλυσίδας',
            role: 'Το κομμάτι που δέχεται τη δύναμη όταν κάνεις πετάλι',
            shape: DynamicPartShape.pipe,
            position: [-2, 24, 2],
            size: [4.2, 82, 4.2],
            axis: DynamicPartAxis.x,
            color: Color(0xFFD6AC44),
            animation: 'pulse',
          ),
          DynamicPartSpec(
            id: 'chain_bottom',
            name: 'Κάτω τμήμα αλυσίδας',
            role: 'Επιστροφή αλυσίδας μέσω τεντωτήρα',
            shape: DynamicPartShape.pipe,
            position: [-2, -16, 2],
            size: [4.2, 82, 4.2],
            axis: DynamicPartAxis.x,
            color: Color(0xFF64748B),
          ),
          DynamicPartSpec(
            id: 'tensioner',
            name: 'Τεντωτήρας (Σασμάν)',
            role: 'Κρατάει την αλυσίδα τεντωμένη και αλλάζει ταχύτητες',
            shape: DynamicPartShape.sphere,
            position: [-42, -18, 4],
            size: [10, 10, 10],
            color: Color(0xFFEF4444),
          ),
        ],
      );
    }

    // 6. WINDOW ROLLER SHUTTER (Ρολό παραθύρου)
    if (_containsAny(norm, const ['ρολο', 'παντζουρ', 'ιμαντ'])) {
      final isElectric = risk.reason == 'electric';
      return Realtime3DBlueprint(
        id: id,
        title: 'Ρολό παραθύρου: $shortLabel',
        summary: 'Ζωντανό 3D σχήμα ρολού με κουτί, άξονα, φυλλαράκια, ιμάντα και κουτί περιέλιξης.',
        categoryId: isElectric ? 'electrical' : 'home_general',
        proType: isElectric ? 'Ηλεκτρολόγος / Τεχνικός Ρολών' : 'Τεχνικός Ρολών / Αλουμινάς',
        warmIntro:
            'Μην αγχώνεσαι — το ρολό που κόλλησε ή έπεσε ο ιμάντας του είναι συνηθισμένη ζημιά. Πάμε να δούμε με ηρεμία τα μέρη του!',
        description:
            'Συνήθως φταίει ο φθαρμένος ιμάντας, ο τεντωτήρας μέσα στο κουτάκι ή ένα φυλλαράκι που στράβωσε στον οδηγό.',
        certainty: isElectric ? 80 : 65,
        isHighRisk: isElectric,
        isUncertain: !isElectric,
        difficulty: isElectric ? 'Υψηλός κίνδυνος' : 'Μέτρια',
        timeEstimate: '20–45 λεπτά',
        costEstimate: '25€ – 85€',
        possibleCauses: const [
          'Φθαρμένος ή κομμένος ιμάντας (κορδέλα)',
          'Χαλαρωμένο ελατήριο στο κουτί περιέλιξης',
          'Φυλλαράκι που σφήνωσε στον πλευρικό οδηγό',
        ],
        tools: const ['Φακός', 'Φωτογραφία για τεχνικό', 'Προσοχή αν είναι βαρύ'],
        steps: const [
          'Μην τραβάς απότομα τον ιμάντα — μπορεί να πέσει απότομα όλο το ρολό.',
          'Έλεγξε οπτικά αν κάποιο φυλλαράκι έχει βγει από τον πλευρικό οδηγό.',
          'Αν είναι ηλεκτρικό ρολό, κλείσε πρώτα τη σχετική ασφάλεια και κάλεσε τεχνικό.',
        ],
        safetyNote: isElectric ? risk.safetyNote : 'Το ρολό έχει βάρος — μην αφήνεις κανέναν από κάτω όταν είναι μισοανεβασμένο.',
        effectMode: isElectric ? EffectMode.electricTrip : EffectMode.none,
        effectOrigin: const [46, -10, 8],
        focusPartIds: const ['strap', 'box_winder'],
        lookPartIds: const ['shaft', 'slats'],
        parts: const [
          DynamicPartSpec(
            id: 'shutter_box',
            name: 'Κουτί ρολού',
            role: 'Επάνω θήκη μηχανισμού (διαφανής σε Τομή)',
            shape: DynamicPartShape.box,
            position: [0, 38, 0],
            size: [116, 30, 34],
            color: Color(0xFFE2E8F0),
            isShell: true,
          ),
          DynamicPartSpec(
            id: 'shaft',
            name: 'Άξονας κύλισης',
            role: 'Τυλίγει τα φυλλαράκια όταν ανεβαίνει το ρολό',
            shape: DynamicPartShape.cylinder,
            position: [0, 38, 0],
            size: [9, 102, 9],
            axis: DynamicPartAxis.x,
            color: Color(0xFF94A3B8),
          ),
          DynamicPartSpec(
            id: 'slats',
            name: 'Φυλλαράκια ρολού',
            role: 'Κύριο πέτασμα που κατεβαίνει στους οδηγούς',
            shape: DynamicPartShape.box,
            position: [-6, -10, 0],
            size: [84, 66, 6],
            color: Color(0xFFCBD5E1),
          ),
          DynamicPartSpec(
            id: 'strap',
            name: 'Ιμάντας (Κορδέλα)',
            role: 'Μεταφέρει την κίνηση από το χέρι στον άξονα',
            shape: DynamicPartShape.pipe,
            position: [46, 12, 8],
            size: [3.2, 58, 3.2],
            axis: DynamicPartAxis.y,
            color: Color(0xFFF59E0B),
            animation: 'pulse',
          ),
          DynamicPartSpec(
            id: 'box_winder',
            name: 'Κουτί περιέλιξης',
            role: 'Μηχανισμός με ελατήριο που μαζεύει τον ιμάντα',
            shape: DynamicPartShape.box,
            position: [46, -24, 8],
            size: [18, 28, 16],
            color: Color(0xFFEF4444),
          ),
          DynamicPartSpec(
            id: 'guide_rail',
            name: 'Πλευρικός οδηγός',
            role: 'Κρατάει τα φυλλαράκια ευθυγραμμισμένα',
            shape: DynamicPartShape.box,
            position: [-48, -10, 0],
            size: [6, 72, 12],
            color: Color(0xFF475569),
          ),
        ],
      );
    }

    // 7. WALL RADIATOR (Καλοριφέρ στον τοίχο)
    if (_containsAny(norm, const ['καλοριφερ', 'θερμαντ', 'σωμα'])) {
      final hasLeak = _containsAny(norm, const ['σταζ', 'νερ', 'διαρρο']);
      return Realtime3DBlueprint(
        id: id,
        title: 'Καλοριφέρ: $shortLabel',
        summary: 'Ζωντανό 3D σχήμα θερμαντικού σώματος με βαλβίδες, σωλήνες και βίδα εξαέρωσης.',
        categoryId: 'hvac',
        proType: 'Υδραυλικός / Τεχνικός Θέρμανσης',
        warmIntro:
            'Μην αγχώνεσαι — το καλοριφέρ στον τοίχο έχει λίγα και ευδιάκριτα εξαρτήματα. Πάμε να τα ελέγξουμε μαζί με ηρεμία!',
        description: hasLeak
            ? 'Όταν στάζει ένα σώμα καλοριφέρ, συνήθως ευθύνεται ο διακόπτης προσαγωγής ή το σφράγισμα στη σύνδεση.'
            : 'Αν το σώμα είναι κρύο στο πάνω μέρος ή κάνει ήχους, συνήθως έχει παγιδευμένο αέρα και χρειάζεται προσεκτική εξαέρωση.',
        certainty: 70,
        isHighRisk: false,
        isUncertain: true,
        difficulty: 'Εύκολη / Προσοχή',
        timeEstimate: '10–20 λεπτά',
        costEstimate: '0€ – 50€',
        possibleCauses: const [
          'Παγιδευμένος αέρας στο πάνω μέρος του σώματος',
          'Χαλαρό ρακόρ ή φθαρμένη φλάντζα στον διακόπτη',
          'Κολλημένος πείρος θερμοστατικής βαλβίδας',
        ],
        tools: const ['Πετσέτα', 'Φλυτζάνι / Μικρό δοχείο', 'Κλειδάκι εξαέρωσης'],
        steps: const [
          'Κλείσε ΠΡΩΤΑ τη θέρμανση/λέβητα και περίμενε να κρυώσει το σώμα πριν πλησιάσεις — το ζεστό νερό καίει.',
          'Βάλε μια πετσέτα και ένα δοχείο κάτω από τη βαλβίδα ή τη βίδα εξαέρωσης.',
          'Αν βλέπεις συνεχή διαρροή, κλείσε τον διακόπτη μόνο αν γυρίζει εύκολα και κάλεσε υδραυλικό.',
        ],
        safetyNote: 'Μην ξεβιδώνεις εξαρτήματα όταν το κύκλωμα είναι καυτό ή υπό υψηλή πίεση.',
        effectMode: hasLeak ? EffectMode.hoseDrip : EffectMode.airFlow,
        effectOrigin: const [48, 28, 0],
        focusPartIds: const ['bleed_valve', 'inlet_valve'],
        lookPartIds: const ['return_pipe', 'panel'],
        parts: const [
          DynamicPartSpec(
            id: 'panel',
            name: 'Σώμα καλοριφέρ',
            role: 'Κύριο πάνελ θέρμανσης (διαφανές σε Τομή)',
            shape: DynamicPartShape.box,
            position: [0, 0, -4],
            size: [92, 66, 16],
            color: Color(0xFFF1F5F9),
            isShell: true,
          ),
          DynamicPartSpec(
            id: 'fin_l',
            name: 'Εσωτερική στήλη (αριστερά)',
            role: 'Κυκλοφορία ζεστού νερού',
            shape: DynamicPartShape.pipe,
            position: [-24, 0, 2],
            size: [5.5, 58, 5.5],
            axis: DynamicPartAxis.y,
            color: Color(0xFF94A3B8),
            animation: 'water',
          ),
          DynamicPartSpec(
            id: 'fin_r',
            name: 'Εσωτερική στήλη (δεξιά)',
            role: 'Κυκλοφορία ζεστού νερού',
            shape: DynamicPartShape.pipe,
            position: [24, 0, 2],
            size: [5.5, 58, 5.5],
            axis: DynamicPartAxis.y,
            color: Color(0xFF94A3B8),
            animation: 'water',
          ),
          DynamicPartSpec(
            id: 'inlet_valve',
            name: 'Διακόπτης προσαγωγής',
            role: 'Ρυθμίζει τη ροή ζεστού νερού στο σώμα',
            shape: DynamicPartShape.cylinder,
            position: [-54, 18, 0],
            size: [8.5, 16, 8.5],
            axis: DynamicPartAxis.x,
            color: Color(0xFFEF4444),
          ),
          DynamicPartSpec(
            id: 'return_pipe',
            name: 'Σωλήνας επιστροφής',
            role: 'Επιστρέφει το νερό προς τον λέβητα',
            shape: DynamicPartShape.pipe,
            position: [-54, -22, 0],
            size: [6.5, 22, 6.5],
            axis: DynamicPartAxis.x,
            color: Color(0xFF3B82F6),
          ),
          DynamicPartSpec(
            id: 'bleed_valve',
            name: 'Βίδα εξαέρωσης',
            role: 'Αφαιρεί τον εγκλωβισμένο αέρα από το πάνω μέρος',
            shape: DynamicPartShape.cylinder,
            position: [50, 26, 0],
            size: [6, 10, 6],
            axis: DynamicPartAxis.x,
            color: Color(0xFFD6AC44),
            animation: 'air',
          ),
        ],
      );
    }

    // 8. MICROWAVE / OVEN (Φούρνος μικροκυμάτων)
    if (_containsAny(norm, const ['μικροκυματ', 'φουρν'])) {
      final isMicrowave = norm.contains('μικροκυματ');
      return Realtime3DBlueprint(
        id: id,
        title: isMicrowave ? 'Φούρνος μικροκυμάτων' : 'Φούρνος: $shortLabel',
        summary: 'Ενδεικτικό 3D σχήμα με καμπίνα, πόρτα, δίσκο, αντίσταση/μαγνήτρο και καλώδιο.',
        categoryId: 'appliances',
        proType: 'Τεχνικός Συσκευών / Ηλεκτρολόγος',
        warmIntro:
            'Μην αγχώνεσαι — αλλά με τους φούρνους και ειδικά τα μικροκύματα πάμε πάντα με έξτρα προσοχή! Έβγαλέ τον από την πρίζα πριν κοιτάξεις οτιδήποτε.',
        description: isMicrowave
            ? 'Ο φούρνος μικροκυμάτων κρατάει υψηλή τάση ακόμα και εκτός πρίζας. Δείχνουμε μόνο τα εξωτερικά σημεία ελέγχου (πόρτα, δίσκος, καλώδιο).'
            : 'Δείχνουμε τα βασικά σημεία ελέγχου (πόρτα, λάστιχο στεγανοποίησης, διακόπτες) χωρίς αποσυναρμολόγηση.',
        certainty: isMicrowave ? 92 : 68,
        isHighRisk: isMicrowave || risk.level == SafetyLevel.high,
        isUncertain: !(isMicrowave || risk.level == SafetyLevel.high),
        difficulty: isMicrowave ? 'Υψηλός κίνδυνος' : 'Προσοχή',
        timeEstimate: 'Έλεγχος μόνο εξωτερικά',
        costEstimate: '30€ – 110€',
        possibleCauses: const [
          'Ασφάλεια ή διακόπτης ασφαλείας πόρτας',
          'Εσωτερική βλάβη στο κύκλωμα θέρμανσης (μόνο από τεχνικό)',
          'Φθαρμένο καλώδιο ή χαλαρή πρίζα',
        ],
        tools: const ['Κανένα άνοιγμα καπακιού', 'Φωτογραφία μοντέλου/ετικέτας'],
        steps: const [
          'Βγάλε τη συσκευή από την πρίζα και άφησέ τη να κρυώσει τελείως.',
          'Μην ανοίξεις το εξωτερικό μεταλλικό περίβλημα (κίνδυνος ηλεκτροπληξίας).',
          'Βγάλε φωτογραφία το ταμπελάκι με το μοντέλο και στείλε το σε τεχνικό συσκευών.',
        ],
        safetyNote: isMicrowave
            ? 'Οι πυκνωτές των μικροκυμάτων μπορούν να κρατήσουν επικίνδυνο φορτίο ακόμα και χωρίς ρεύμα. Μην ανοίξεις ποτέ το σώμα.'
            : risk.safetyNote,
        effectMode: (isMicrowave || risk.level == SafetyLevel.high) ? EffectMode.electricTrip : EffectMode.none,
        effectOrigin: const [28, 6, 16],
        focusPartIds: const ['magnetron', 'cable'],
        lookPartIds: const ['door_glass', 'panel_ctrl'],
        parts: const [
          DynamicPartSpec(
            id: 'chassis',
            name: 'Περίβλημα συσκευής',
            role: 'Εξωτερική μεταλλική καμπίνα (διαφανής σε Τομή)',
            shape: DynamicPartShape.box,
            position: [0, 0, -4],
            size: [108, 64, 58],
            color: Color(0xFF475569),
            isShell: true,
          ),
          DynamicPartSpec(
            id: 'door_glass',
            name: 'Πόρτα / Τζάμι',
            role: 'Έλεγξε αν κλείνει και κουμπώνει καλά εξωτερικά',
            shape: DynamicPartShape.box,
            position: [-14, 0, 26],
            size: [68, 48, 5],
            color: Color(0xFF38BDF8),
            alpha: 0.48,
          ),
          DynamicPartSpec(
            id: 'turntable',
            name: 'Δίσκος / Σχάρα',
            role: 'Περιστρεφόμενη βάση στο εσωτερικό της καμπίνας',
            shape: DynamicPartShape.ring,
            position: [-14, -18, 0],
            size: [22, 5, 12],
            axis: DynamicPartAxis.y,
            color: Color(0xFFCBD5E1),
          ),
          DynamicPartSpec(
            id: 'magnetron',
            name: 'Μονάδα θέρμανσης',
            role: 'Υψηλή τάση — έλεγχος ΜΟΝΟ από πιστοποιημένο τεχνικό',
            shape: DynamicPartShape.cylinder,
            position: [28, 6, 0],
            size: [14, 24, 14],
            axis: DynamicPartAxis.y,
            color: Color(0xFFEF4444),
            animation: 'pulse',
          ),
          DynamicPartSpec(
            id: 'panel_ctrl',
            name: 'Πίνακας ελέγχου',
            role: 'Κουμπιά λειτουργίας και χρονοδιακόπτης',
            shape: DynamicPartShape.box,
            position: [36, 0, 26],
            size: [24, 48, 6],
            color: Color(0xFF94A3B8),
          ),
          DynamicPartSpec(
            id: 'cable',
            name: 'Καλώδιο τροφοδοσίας',
            role: 'Αποσύνδεσε από την πρίζα πριν από κάθε έλεγχο',
            shape: DynamicPartShape.pipe,
            position: [62, -18, -16],
            size: [4.2, 34, 4.2],
            axis: DynamicPartAxis.x,
            color: Color(0xFFF59E0B),
          ),
        ],
      );
    }

    // 9. UNIVERSAL FALLBACK (for literally ANY other description in Greek!)
    final isWater = _containsAny(norm, const ['νερ', 'σταζ', 'διαρρο', 'υγρ', 'τρεχ', 'πλημμ']);
    final isAir = _containsAny(norm, const ['αερ', 'φυσα', 'θορυβ', 'βουιζ', 'μυριζ']);
    final isHighRisk = risk.level == SafetyLevel.high;

    final effect = isHighRisk
        ? (risk.reason == 'gas' ? EffectMode.tireLeak : EffectMode.electricTrip)
        : (isWater ? EffectMode.hoseDrip : (isAir ? EffectMode.airFlow : EffectMode.none));

    final warmIntro = isHighRisk
        ? 'Πάμε με μεγάλη προσοχή εδώ — η ασφάλειά σου προέχει! Σου έφτιαξα ένα ενδεικτικό 3D διάγραμμα μόνο για ασφαλή εποπτεία:'
        : 'Μην αγχώνεσαι — πάμε να το δούμε μαζί βήμα-βήμα! Δεν είχα έτοιμο οδηγό για «$shortLabel», οπότε σου έφτιαξα ένα ζωντανό 3D σχήμα με τα βασικά σημεία ελέγχου.';

    return Realtime3DBlueprint(
      id: id,
      title: shortLabel,
      summary: 'Δυναμικό 3D διάγραμμα για «$shortLabel» με 5 βασικά σημεία ελέγχου.',
      categoryId: isHighRisk
          ? (risk.reason == 'brakes' ? 'automotive' : 'electrical')
          : (isWater ? 'plumbing' : 'home_general'),
      proType: risk.proType,
      warmIntro: warmIntro,
      description: isHighRisk
          ? 'Εντοπίστηκε ένδειξη υψηλού κινδύνου (${_reasonLabel(risk.reason)}). Δεν δείχνουμε αποσυναρμολόγηση — μόνο τα σημεία που χρειάζονται προσοχή και τον κατάλληλο τεχνικό.'
          : 'Αυτό το 3D σχήμα δημιουργήθηκε σε πραγματικό χρόνο για να σε βοηθήσει να δεις λογικά τη διάταξη (σώμα, σύνδεσμο, διακόπτη/βαλβίδα, σφράγισμα, βίδα). Δώσε μου λίγες παραπάνω λεπτομέρειες ή μια φωτογραφία αν θέλεις πιο στοχευμένη βοήθεια!',
      certainty: isHighRisk ? 86 : 48,
      isHighRisk: isHighRisk,
      isUncertain: !isHighRisk,
      difficulty: isHighRisk ? 'Υψηλός κίνδυνος' : 'Θέλει έλεγχο',
      timeEstimate: isHighRisk ? 'Άμεσα τεχνικός' : '10–20 λεπτά',
      costEstimate: 'Ανάλογα τη βλάβη',
      possibleCauses: [
        isHighRisk
            ? 'Πρόβλημα αυξημένης επικινδυνότητας (${_reasonLabel(risk.reason)})'
            : 'Χαλαρή σύνδεση, βίδα ή σφράγισμα',
        isWater
            ? 'Πιθανή φθορά φλάντζας ή συνδέσμου'
            : 'Φυσιολογική φθορά από τη χρήση',
        'Χρειάζεται κοντινή φωτογραφία για ακριβέστερη εκτίμηση',
      ],
      tools: const ['Φακός', 'Φωτογραφία βλάβης'],
      steps: isHighRisk
          ? [
              'Σταμάτησε τη χρήση του αντικειμένου/συστήματος αμέσως.',
              'Καλύτερα μην ανοίξεις ή πειράξεις τίποτα εδώ — δεν αξίζει το ρίσκο.',
              'Τράβηξε μια φωτογραφία από ασφαλή απόσταση και κάλεσε ${risk.proType}.',
            ]
          : [
              'Ασφάλισε πρώτα τον χώρο (κλείσε ρεύμα/νερό αν εμπλέκονται).',
              'Κοίτα προσεκτικά τα επισημασμένα σημεία στο 3D (σύνδεσμο, βαλβίδα, βίδα).',
              'Μην βάζεις υπερβολική δύναμη — αν κολλάει, τράβηξε φωτογραφία για τεχνικό.',
            ],
      safetyNote: risk.safetyNote,
      effectMode: effect,
      effectOrigin: const [42, 4, 8],
      focusPartIds: isHighRisk ? const ['valve', 'seal'] : const ['valve', 'screw'],
      lookPartIds: const ['pipe'],
      parts: [
        const DynamicPartSpec(
          id: 'body',
          name: 'Κύριο σώμα / Πλαίσιο',
          role: 'Βασικό περίβλημα του αντικειμένου (διαφανές σε Τομή)',
          shape: DynamicPartShape.box,
          position: [0, 0, 0],
          size: [84, 58, 48],
          color: Color(0xFF94A3B8),
          isShell: true,
        ),
        DynamicPartSpec(
          id: 'pipe',
          name: isWater ? 'Σωλήνας / Ροή' : (isHighRisk ? 'Καλώδιο / Γραμμή' : 'Άξονας / Σύνδεση'),
          role: 'Συνδέει το κύριο σώμα με το εξωτερικό δίκτυο ή κίνηση',
          shape: DynamicPartShape.pipe,
          position: [52, -8, 0],
          size: [7, 52, 7],
          axis: DynamicPartAxis.x,
          color: isWater
              ? const Color(0xFF38BDF8)
              : (isHighRisk ? const Color(0xFFF59E0B) : const Color(0xFF64748B)),
          animation: isWater ? 'water' : (isAir ? 'air' : (isHighRisk ? 'electric' : 'none')),
        ),
        DynamicPartSpec(
          id: 'valve',
          name: isWater ? 'Βαλβίδα / Ρυθμιστής' : 'Διακόπτης / Μοχλός',
          role: 'Βασικό σημείο ελέγχου ή διακοπής λειτουργίας',
          shape: DynamicPartShape.cylinder,
          position: [44, 14, 10],
          size: [11, 16, 11],
          axis: DynamicPartAxis.z,
          color: isHighRisk ? const Color(0xFFDC2626) : const Color(0xFF2563EB),
          animation: 'pulse',
        ),
        const DynamicPartSpec(
          id: 'seal',
          name: 'Σφράγισμα / Ροδέλα',
          role: 'Εξασφαλίζει στεγανότητα και σταθερή εφαρμογή',
          shape: DynamicPartShape.ring,
          position: [38, -8, 0],
          size: [14, 6, 7],
          axis: DynamicPartAxis.x,
          color: Color(0xFF1F2937),
        ),
        const DynamicPartSpec(
          id: 'screw',
          name: 'Βίδα / Στήριγμα',
          role: 'Συγκρατεί το καπάκι ή τον μηχανισμό στη θέση του',
          shape: DynamicPartShape.sphere,
          position: [-26, 20, 24],
          size: [7, 7, 7],
          color: Color(0xFFD6AC44),
        ),
      ],
    );
  }

  static Realtime3DResult _toResult(Realtime3DBlueprint bp) {
    final safeParts = bp.parts.isNotEmpty
        ? bp.parts
        : const [
            DynamicPartSpec(
              id: 'body',
              name: 'Κύριο σώμα',
              role: 'Βασικό σώμα προς έλεγχο',
              shape: DynamicPartShape.box,
              position: [0, 0, 0],
              size: [80, 56, 46],
              color: Color(0xFF94A3B8),
              isShell: true,
            ),
          ];

    final partsMap = <String, PartInfo>{
      for (final p in safeParts)
        p.id: PartInfo(
          id: p.id,
          name: p.name,
          role: p.role,
          anchor: p.position,
        ),
    };

    final faultId = '${bp.id}_fault';
    final fault = DiagnosisFault(
      id: faultId,
      title: bp.title,
      shortTitle: bp.isHighRisk ? 'Ασφάλεια' : 'Έλεγχος 3D',
      certainty: bp.certainty,
      isUncertain: bp.isUncertain,
      isHighRisk: bp.isHighRisk,
      description: bp.description,
      possibleCauses: bp.possibleCauses,
      difficulty: bp.difficulty,
      timeEstimate: bp.timeEstimate,
      costEstimate: bp.costEstimate,
      tools: bp.tools,
      steps: bp.steps,
      safetyNote: bp.safetyNote,
      focusParts: bp.focusPartIds.isNotEmpty ? bp.focusPartIds : [safeParts.first.id],
      lookParts: bp.lookPartIds,
      effectMode: bp.effectMode,
      proType: bp.proType,
    );

    final nodeId = '${bp.id}_node';
    final issue = RepairIssue(
      id: bp.id,
      categoryId: bp.categoryId,
      title: bp.title,
      summary: bp.summary,
      sceneType: SceneType.dynamic,
      defaultNodeId: nodeId,
      defaultFaultId: faultId,
      keywords: [bp.title.toLowerCase()],
      parts: partsMap,
      nodes: {
        nodeId: DiagnosisNode(
          id: nodeId,
          stepTitle: 'Αρχικός έλεγχος',
          question: 'Θέλεις να δεις τα σημεία ελέγχου στο 3D σχήμα;',
          options: [
            DiagnosisOption(label: 'Ναι, δείξε μου το 3D', faultId: faultId),
          ],
        ),
      },
      faults: {faultId: fault},
      dynamicParts: safeParts,
      effectOrigin: bp.effectOrigin,
      isDynamic: true,
    );

    return Realtime3DResult(
      issue: issue,
      faultId: faultId,
      warmReply: bp.warmIntro,
      blueprint: bp,
    );
  }

  static String _shortTitle(String raw) {
    final t = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (t.isEmpty) return 'Επισκευή 3D';
    final capped = t.length > 34 ? '${t.substring(0, 31).trim()}…' : t;
    return capped[0].toUpperCase() + capped.substring(1);
  }

  static String _reasonLabel(String reason) {
    switch (reason) {
      case 'gas':
        return 'αέριο / υγραέριο';
      case 'fire':
        return 'φωτιά / καπνός';
      case 'electric':
        return 'ηλεκτρικό ρεύμα';
      case 'brakes':
        return 'φρένα / οδήγηση';
      case 'roof':
        return 'ύψος / στέγη';
      default:
        return 'άγνωστη βλάβη';
    }
  }

  static bool _containsAny(String normalizedText, List<String> terms) {
    for (final t in terms) {
      if (normalizedText.contains(DiagnosisMatcher.normalizeGreek(t))) {
        return true;
      }
    }
    return false;
  }
}

class _RiskInfo {
  final SafetyLevel level;
  final String reason;
  final String proType;
  final String safetyNote;

  const _RiskInfo({
    required this.level,
    required this.reason,
    required this.proType,
    required this.safetyNote,
  });
}
