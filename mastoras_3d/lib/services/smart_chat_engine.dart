import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/repair_models.dart';
import 'diagnosis_matcher.dart';

/// Context-aware conversational engine for «Μάστορας 3D».
///
/// Works 100% locally (0€) with natural Greek follow-up answers and supports
/// an optional live AI endpoint via `--dart-define=AI_CHAT_ENDPOINT=https://...`.
class SmartChatEngine {
  static const String aiEndpoint = String.fromEnvironment('AI_CHAT_ENDPOINT');
  static bool get hasLiveAiEndpoint => aiEndpoint.trim().isNotEmpty;

  static int _variantIdx = 0;

  static String normalizeForChat(String raw) {
    var norm = DiagnosisMatcher.normalizeGreek(raw);
    const replacements = <String, String>{
      'γρηγορα': 'γρηγορα',
      'grigora': 'γρηγορα',
      'taxitita': 'ταχυτητα',
      'km/h': 'χιλιομετρ',
      'km': 'χιλιομετρ',
      '4×4': '4x4',
      'τεσσερις': '4',
      'τεσσερεις': '4',
      'τεσσερα': '4',
      'efxaristo': 'ευχαριστω',
      'eyxaristo': 'ευχαριστω',
      'geia': 'γεια',
      'ok': 'οκ',
      'thanks': 'ευχαριστω',
    };
    replacements.forEach((k, v) {
      norm = norm.replaceAll(k, v);
    });
    return norm;
  }

  /// Returns true when [raw] looks like a follow-up question or remark about
  /// the currently active issue/fault rather than a brand-new repair topic.
  static bool isFollowUp(String raw, {required RepairIssue currentIssue}) {
    final norm = normalizeForChat(raw);
    if (norm.isEmpty) return false;

    const followUpTriggers = [
      'ποσο γρηγορ',
      'ταχυτητ',
      'χιλιομετρ',
      '4 ροδ',
      '4 τροχ',
      'ολες τις ροδ',
      'ολουσ τουσ τροχ',
      'ολες',
      'πισωκινητ',
      'μπροστοκινητ',
      'πισω η μπροστα',
      'μπροστα η πισω',
      '4x4',
      'τετρακιν',
      'πως βγαζ',
      'πως τα βγαζ',
      'πως τις βγαζ',
      'να βγαλ',
      'βγαλω',
      'αφαιρ',
      'νουμερ',
      'διαστασ',
      'μεγεθ',
      'αγορασ',
      'ποσο καν',
      'κοστ',
      'τιμη',
      'γαντι',
      'κρυο',
      'βραδυ',
      'νυχτ',
      'σφιξ',
      'ξανασφιξ',
      'εντατηρ',
      'βημα ',
      'εξηγησ',
      'δεν καταλαβ',
      'πιο απλα',
      'εργαλει',
      'τι χρειαζ',
      'χρονο',
      'ποση ωρα',
      'δυσκολ',
      'ευκολ',
      'ευχαριστ',
      'να σαι καλα',
      'τελει',
      'ωραια',
      'καλα',
      'γεια',
      'καλημερ',
      'καλησπερ',
      'καληνυχτ',
      '3d',
      'σχημα',
      'τεχνικ',
      'τηλεφων',
      'να βαλω και',
    ];

    for (final t in followUpTriggers) {
      if (norm.contains(t)) return true;
    }

    if (norm == 'οκ' || norm == 'ναι' || norm == 'οχι' || norm == 'οχ' || norm == 'μμ') {
      return true;
    }

    return false;
  }

  /// Generates a specific, natural Greek follow-up reply using the current
  /// issue, fault, and chat history without repeating the full card.
  static String replyLocal({
    required String rawMessage,
    required RepairIssue issue,
    required DiagnosisFault fault,
    required List<ChatEntry> history,
  }) {
    final norm = normalizeForChat(rawMessage);
    final isSnow = issue.id == 'snow_chains';
    final isSocks = fault.id == 'snow_socks';
    final isSpare = fault.id == 'change_spare';

    // 1. Step-by-step explanation ("βήμα 2", "εξήγησε", "δεν κατάλαβα")
    final stepMatch = RegExp(r'βημα\s*(\d+)').firstMatch(norm);
    if (stepMatch != null) {
      final num = int.tryParse(stepMatch.group(1) ?? '');
      if (num != null && num >= 1 && num <= fault.steps.length) {
        final stepText = fault.steps[num - 1];
        return 'Πάμε πιο απλά στο **βήμα $num** για το «${issue.title}»:\n$stepText\n\nΑν κάτι σε δυσκολεύει σε αυτό το σημείο, πες μου ποιο ακριβώς κομμάτι κοιτάς και θα σε καθοδηγήσω.';
      }
      return 'Αυτό το πρόβλημα έχει **${fault.steps.length} βήματα**. Πες μου ποιον αριθμό θέλεις να σου εξηγήσω πιο απλά (π.χ. «βήμα 2»)!';
    }
    if (norm.contains('εξηγησ') || norm.contains('δεν καταλαβ') || norm.contains('πιο απλα')) {
      final firstTwo = fault.steps.take(2).toList();
      final preview = firstTwo.asMap().entries.map((e) => '${e.key + 1}. ${e.value}').join('\n');
      return 'Κανένα πρόβλημα, στο λέω πιο απλά! Για το **${fault.title}**, ξεκινάμε ήρεμα:\n$preview\n\nΠες μου σε ποιο σημείο έχεις κολλήσει (ή πάτα το 3D σχήμα για να το δεις οπτικά).';
    }

    // 2. Speed questions
    if (norm.contains('γρηγορ') || norm.contains('ταχυτητ') || norm.contains('χιλιομετρ')) {
      if (isSocks) {
        return 'Με **χιονοκουβέρτες** πήγαινε ήρεμα — **έως 30–40 χλμ/ώρα** το πολύ! Απόφυγε απότομα φρεναρίσματα και βγάλ’ τες αμέσως μόλις βγεις σε καθαρή άσφαλτο για να μη σκιστούν.';
      }
      if (isSnow) {
        return 'Με **μεταλλικές αλυσίδες χιονιού** κράτα ταχύτητα **έως 40–50 χλμ/ώρα** (όχι παραπάνω!). Σταμάτα οπωσδήποτε μετά τα πρώτα **50–100 μέτρα** να ελέγξεις ότι είναι σφιχτές και βγάλ’ τες μόλις δεις στεγνή/καθαρή άσφαλτο.';
      }
      if (isSpare) {
        return 'Αν έβαλες μικρή ρεζέρβα ανάγκης (space saver), **μην ξεπερνάς τα 80 χλμ/ώρα** και πήγαινε άμεσα σε βουλκανιζατέρ. Θυμήσου να ξαναελέγξεις τα μπουλόνια στα **50–100 χλμ**!';
      }
      return 'Για το **${issue.title}**, καλύτερα να πηγαίνεις πάντα συντηρητικά και με ασφάλεια. Αν μιλάς για οδήγηση μετά την επισκευή, τσέκαρε πρώτα ότι όλα είναι σταθερά πριν ανεβάσεις ταχύτητα.';
    }

    // 3. 4 wheels / front vs rear / AWD
    if (norm.contains('4 ροδ') ||
        norm.contains('4 τροχ') ||
        norm.contains('ολες') ||
        norm.contains('πισωκινητ') ||
        norm.contains('μπροστοκινητ') ||
        norm.contains('4x4') ||
        norm.contains('τετρακιν') ||
        norm.contains('να βαλω και')) {
      if (isSnow || norm.contains('χιον') || norm.contains('ροδ') || norm.contains('αλυσιδ')) {
        return 'Οι αλυσίδες μπαίνουν στους **κινητήριους τροχούς**:\n• **Μπροστινή κίνηση** (τα περισσότερα αυτοκίνητα): μόνο στους **2 μπροστινούς**.\n• **Πίσω κίνηση**: μόνο στους **2 πίσω**.\n• **Τετρακίνηση (4×4)**: δες οπωσδήποτε το εγχειρίδιο του κατασκευαστή (άλλοι θέλουν μπροστά, άλλοι πίσω ή και στους 4).\n\nΔεν χρειάζεται να βάλεις και στις 4 ρόδες σε απλό προσθιοκίνητο ή πισωκίνητο!';
      }
      return 'Αυτό εξαρτάται από το ποιοι τροχοί δίνουν κίνηση στο αυτοκίνητο. Αν είναι μπροστοκίνητο, δουλεύουμε στους μπροστινούς· αν είναι 4×4, τσεκάρουμε πρώτα το εγχειρίδιο κατασκευαστή.';
    }

    // 4. Removal questions
    if (norm.contains('βγαζ') || norm.contains('βγαλ') || norm.contains('βγουν') || norm.contains('αφαιρ')) {
      if (isSnow) {
        return 'Για να τις **βγάλεις** εύκολα και με ασφάλεια:\n1. Σταμάτα εκτός δρόμου με αλάρμ, χειρόφρενο & ανακλαστικό γιλέκο.\n2. Ξεκλείδωσε τον κίτρινο εντατήρα και τη λαβή κουμπώματος μπροστά.\n3. Ξεκλείδωσε το πίσω συρματόσχοινο ψηλά (ΠΟΤΕ κάτω από το αμάξι).\n4. Άπλωσε την αλυσίδα κάτω, κύλισε μισή στροφή το αμάξι να ελευθερωθεί και μάζεψέ τη!\n\nΒγάλ’ τες μόλις δεις καθαρή άσφαλτο για να μην χαλάσουν ούτε οι αλυσίδες ούτε τα λάστιχα.';
      }
      return 'Πριν αφαιρέσεις οποιοδήποτε κομμάτι στο **${issue.title}**, σιγουρέψου ότι είναι ασφαλής ο χώρος (κλειστό ρεύμα/νερό/χειρόφρενο). Αν ζορίζεται, μην βάλεις δύναμη — στείλε μια φωτογραφία ή ρώτα τεχνικό!';
    }

    // 5. Tire size / buying / cost
    if (norm.contains('νουμερ') ||
        norm.contains('διαστασ') ||
        norm.contains('μεγεθ') ||
        norm.contains('αγορασ') ||
        norm.contains('ποσο καν') ||
        norm.contains('κοστ') ||
        norm.contains('τιμη')) {
      if (isSnow) {
        return 'Για το **σωστό νούμερο**, κοίτα στο πλαϊνό του ελαστικού σου — θα δεις έναν κωδικό όπως **`205/55 R16`**. Αυτόν ακριβώς τον γράφεις/δείχνεις στο κατάστημα (ή στον πίνακα πίσω από το κουτί των αλυσίδων).\n\nΕνδεικτικό κόστος: μεταλλικές αλυσίδες ~**25–60 €**, χιονοκουβέρτες ~**35–80 €**.';
      }
      return 'Για το **${fault.title}**, το εκτιμώμενο κόστος είναι περίπου **${fault.costEstimate}**. Αν χρειάζεσαι ανταλλακτικό, βγάλε μια φωτογραφία το ταμπελάκι ή το παλιό κομμάτι για να πάρεις το ακριβώς σωστό μέγεθος!';
    }

    // 6. Gloves / cold / night / re-tightening
    if (norm.contains('γαντι') ||
        norm.contains('κρυο') ||
        norm.contains('βραδυ') ||
        norm.contains('νυχτ') ||
        norm.contains('σφιξ') ||
        norm.contains('ξανασφιξ') ||
        norm.contains('εντατηρ')) {
      if (isSnow) {
        return 'Πολύ χρήσιμη ερώτηση! Στο κρύο & τη νύχτα:\n• **Γάντια**: αδιάβροχα ή εργασίας σώζουν τα χέρια σου από το μέταλλο και τον πάγο.\n• **Φως**: βάλε τον φακό του κινητού σε ένα στέγαστρο/στήριγμα (ή φακό κεφαλής).\n• **Ασφάλεια**: φόρεσε οπωσδήποτε ανακλαστικό γιλέκο και άναψε αλάρμ.\n• **Ξανασφίξιμο**: μετά από **50–100 μέτρα**, σταμάτα 1 λεπτό και τέντωσε ξανά τον κίτρινο εντατήρα — είναι το μυστικό για να μη φύγει η αλυσίδα!';
      }
      return 'Φρόντισε να έχεις καλό φωτισμό, γάντια αν υπάρχει κρύο/υγρασία και άνετο χώρο. Αν είναι βράδυ σε δρόμο, μην ξεχάσεις αλάρμ και ανακλαστικό γιλέκο!';
    }

    // 7. Tools / Time / Difficulty
    if (norm.contains('εργαλει') || norm.contains('τι χρειαζ')) {
      return 'Για το **${fault.title}** θα χρειαστείς:\n${fault.tools.map((t) => '• $t').join('\n')}';
    }
    if (norm.contains('χρονο') || norm.contains('ποση ωρα') || norm.contains('ποσο θα παρ')) {
      return 'Συνήθως παίρνει περίπου **${fault.timeEstimate}** (με ηρεμία και χωρίς βιασύνη!).';
    }
    if (norm.contains('δυσκολ') || norm.contains('ευκολ')) {
      return 'Ο βαθμός δυσκολίας εδώ είναι **${fault.difficulty}**. Αν κάπου σε δυσκολέψει, σταμάτα και ρώτα με ή κάλεσε τεχνικό — δεν υπάρχει κανένα άγχος!';
    }

    // 8. 3D / Technician guidance
    if (norm.contains('3d') || norm.contains('σχημα')) {
      return 'Πάτα το κουμπί **«Δείξε μου πού είναι (3D)»** κάτω από την κάρτα (ή την καρτέλα **3D Οδηγός**). Μπορείς να το γυρίσεις με το δάχτυλο και να πατήσεις κάθε εξάρτημα να δεις τι κάνει!';
    }
    if (norm.contains('τεχνικ') || norm.contains('τηλεφων')) {
      return 'Αν προτιμάς να το δει ειδικός, πάτα **«Τεχνικοί»** κάτω δεξιά — έχω ήδη ετοιμάσει την περιγραφή σου για **${fault.proType}** ώστε να τη στείλεις με ένα πάτημα!';
    }

    // 9. Natural thanks / greetings / confirmations (rotating so it never repeats robotically!)
    if (norm.contains('ευχαριστ') || norm.contains('να σαι καλα')) {
      return _pick([
        'Να ’σαι καλά! Εδώ είμαι αν χρειαστείς οτιδήποτε άλλο — καλή και ασφαλή συνέχεια!',
        'Παρακαλώ πολύ! Ό,τι κι αν προκύψει στην πορεία, γράψε μου ελεύθερα.',
        'Χαρά μου να βοηθάω! Πήγαινε ήρεμα και με ασφάλεια.',
      ]);
    }
    if (norm.contains('τελει') || norm.contains('ωραια') || norm == 'οκ' || norm == 'καλα') {
      return _pick([
        'Τέλεια! Πες μου αν θέλεις να δούμε κάποιο βήμα πιο αναλυτικά ή να ανοίξουμε το 3D.',
        'Ωραία! Αν προκύψει καμία απορία όσο το δοκιμάζεις, γράψε μου αμέσως.',
        'Σούπερ! Θέλεις να τσεκάρουμε κάτι ακόμα για το «${issue.title}»;',
      ]);
    }
    if (norm == 'ναι' || norm == 'οχι' || norm == 'οχ') {
      return _pick([
        'Κατάλαβα! Πες μου με λίγα λόγια τι βλέπεις μπροστά σου για να σε πάω στο σωστό βήμα.',
        'Έγινε! Μπορείς να διαλέξεις μια επιλογή από πάνω ή να μου γράψεις ακριβώς τι χρειάζεσαι.',
      ]);
    }
    if (norm.contains('γεια') || norm.contains('καλημερ') || norm.contains('καλησπερ') || norm.contains('καληνυχτ')) {
      return _pick([
        'Γεια σου! Τι μπορώ να σε βοηθήσω να δούμε σήμερα για το «${issue.title}» ή για κάποιο άλλο θέμα;',
        'Καλώς ήρθες! Πες μου με απλά λόγια τι έγινε και πάμε να το λύσουμε μαζί.',
      ]);
    }

    // 10. Context-aware helpful fallback (never dumps the same greeting/card again!)
    final askedCount = history.where((h) => h.isUser).length;
    if (askedCount >= 2) {
      return 'Για το **${fault.title}**, μπορώ να σου πω αμέσως για **ταχύτητα**, **αφαίρεση**, **νούμερο/κόστος**, **εργαλεία** ή να σου εξηγήσω **κάποιο βήμα πιο απλά** (π.χ. «βήμα 2»). Τι από αυτά θα σε βοηθούσε;';
    }
    return 'Μαζί είμαστε στο **${issue.title}** (${fault.title}). Ρώτησέ με ό,τι απορία έχεις — π.χ. για κόστος, εργαλεία, βήμα-βήμα οδηγίες ή πώς να το δεις στο 3D!';
  }

  /// Optional live AI API hook. Returns `null` when no endpoint is configured
  /// or when the request fails, so the local engine answers seamlessly at 0€.
  static Future<String?> fetchAiReply({
    required String rawMessage,
    required RepairIssue issue,
    required DiagnosisFault fault,
    required List<ChatEntry> history,
  }) async {
    if (!hasLiveAiEndpoint) return null;
    try {
      final uri = Uri.parse(aiEndpoint.trim());
      final resp = await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'message': rawMessage,
              'issueTitle': issue.title,
              'faultTitle': fault.title,
              'steps': fault.steps,
              'history': history
                  .take(10)
                  .map((h) => {
                        'role': h.isUser ? 'user' : 'assistant',
                        'text': h.text,
                      })
                  .toList(),
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final data = jsonDecode(resp.body);
        if (data is Map && data['reply'] is String) {
          final reply = (data['reply'] as String).trim();
          if (reply.isNotEmpty) return reply;
        }
      }
    } catch (_) {
      // Silent fallback to local SmartChatEngine
    }
    return null;
  }

  static String _pick(List<String> options) {
    final res = options[_variantIdx % options.length];
    _variantIdx++;
    return res;
  }
}
