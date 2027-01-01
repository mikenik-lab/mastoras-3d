import '../data/repair_catalog.dart';
import '../models/repair_models.dart';

class DiagnosisMatch {
  final RepairIssue issue;
  final String? directFaultId;
  final int score;

  const DiagnosisMatch({
    required this.issue,
    this.directFaultId,
    required this.score,
  });
}

class DiagnosisMatcher {
  static String normalizeGreek(String input) {
    final lower = input.toLowerCase().trim();
    const map = {
      'ά': 'α', 'έ': 'ε', 'ή': 'η', 'ί': 'ι', 'ΐ': 'ι', 'ϊ': 'ι',
      'ό': 'ο', 'ύ': 'υ', 'ΰ': 'υ', 'ϋ': 'υ', 'ώ': 'ω', 'ς': 'σ',
    };
    final sb = StringBuffer();
    for (final rune in lower.runes) {
      final ch = String.fromCharCode(rune);
      sb.write(map[ch] ?? ch);
    }
    return sb
        .toString()
        .replaceAll(RegExp(r'\bμοπυ\b'), 'μου')
        .replaceAll(RegExp(r'\bμαπυ\b'), 'μου')
        .replaceAll(RegExp(r'\bαμαχυ\b'), 'αμαξι');
  }

  static DiagnosisMatch? findBestMatch(String rawText) {
    final text = normalizeGreek(rawText);
    if (text.isEmpty) return null;

    DiagnosisMatch? best;

    for (final issue in RepairCatalog.allIssues) {
      int score = 0;
      final normTitle = normalizeGreek(issue.title);
      if (text.contains(normTitle)) score += 6;

      for (final kw in issue.keywords) {
        final normKw = normalizeGreek(kw);
        if (text.contains(normKw)) {
          score += normKw.length >= 6 ? 3 : 2;
        }
      }

      // Strong priority for car snow chains vs. bicycle chain typos/mixed phrasing
      if (issue.id == 'snow_chains') {
        final hasSnow = text.contains('χιον') || text.contains('χιονοκουβερτ');
        final hasChainAndCar = text.contains('αλυσιδ') &&
            (text.contains('αυτοκιν') ||
                text.contains('αμαξ') ||
                text.contains('ροδ') ||
                text.contains('λαστιχ') ||
                text.contains('αξον'));
        if (hasSnow || hasChainAndCar) {
          score += 10;
        }
      }

      if (score > 0) {
        String? directFault;
        if (issue.id == 'cistern') {
          if (text.contains('εντοιχ')) {
            directFault = 'builtin_uncertain';
          } else if (text.contains('τσιμουχ') || text.contains('καμπαν')) {
            directFault = 'bell_gasket';
          } else if (text.contains('σπιραλ') || text.contains('πατωμα')) {
            directFault = 'hose_leak';
          } else if (text.contains('αργα') || text.contains('δεν γεμιζ')) {
            directFault = 'slow_fill';
          }
        } else if (issue.id == 'snow_chains') {
          if (text.contains('κουβερτ') || text.contains('υφασμ')) {
            directFault = 'snow_socks';
          } else if (text.contains('4x4') || text.contains('4×4') || text.contains('τετρακιν')) {
            directFault = 'chains_awd';
          } else if (text.contains('πισωκινητ') || text.contains('πισω κινησ')) {
            directFault = 'chains_metal_rear';
          }
        } else if (issue.id == 'breaker_panel' &&
            (text.contains('καμεν') ||
                text.contains('σπινθηρ') ||
                text.contains('καπν') ||
                text.contains('φωτι') ||
                text.contains('φλογ') ||
                text.contains('ηλεκτροπληξ') ||
                text.contains('μαυρ') ||
                text.contains('ζεστ'))) {
          directFault = 'electric_danger';
        } else if (issue.id == 'dead_outlet' &&
            (text.contains('σπινθηρ') ||
                text.contains('μαυρ') ||
                text.contains('καμεν') ||
                text.contains('βρεγμ') ||
                text.contains('ζεστ') ||
                text.contains('καπν') ||
                text.contains('φωτι') ||
                text.contains('φλογ') ||
                text.contains('σπασμ') ||
                text.contains('μυριζ'))) {
          directFault = 'outlet_danger';
        } else if (issue.id == 'washing_machine' &&
            (text.contains('καμεν') ||
                text.contains('καπν') ||
                text.contains('φωτι') ||
                text.contains('μυριζ'))) {
          directFault = 'washer_uncertain';
        } else if (issue.id == 'oven_repair' &&
            (text.contains('καπν') ||
                text.contains('φωτι') ||
                text.contains('φλογ') ||
                text.contains('σπινθηρ') ||
                text.contains('καμεν') ||
                text.contains('μυριζ') ||
                text.contains('μαυρ') ||
                text.contains('ρευμα') ||
                text.contains('ηλεκτροπληξ') ||
                text.contains('ρελε'))) {
          directFault = 'oven_danger';
        } else if (issue.id == 'oven_repair') {
          if (text.contains('λαμπ')) {
            directFault = 'oven_light_bulb';
          } else if (text.contains('λαστιχ') || text.contains('πορτ')) {
            directFault = 'oven_door_gasket';
          } else if (text.contains('δεν ζεσταιν') || text.contains('δεν ψην') || text.contains('αντιστασ')) {
            directFault = 'oven_no_heat';
          }
        }

        if (best == null || score > best.score) {
          best = DiagnosisMatch(
            issue: issue,
            directFaultId: directFault,
            score: score,
          );
        }
      }
    }

    return best;
  }

  static List<RepairIssue> searchIssues(String rawText) {
    final text = normalizeGreek(rawText);
    if (text.isEmpty) return RepairCatalog.allIssues;

    final scored = <MapEntry<RepairIssue, int>>[];
    for (final issue in RepairCatalog.allIssues) {
      int score = 0;
      if (normalizeGreek(issue.title).contains(text)) score += 5;
      if (normalizeGreek(issue.summary).contains(text)) score += 2;
      for (final kw in issue.keywords) {
        if (normalizeGreek(kw).contains(text) || text.contains(normalizeGreek(kw))) {
          score += 2;
        }
      }
      if (score > 0) scored.add(MapEntry(issue, score));
    }
    scored.sort((a, b) => b.value.compareTo(a.value));
    return scored.map((e) => e.key).toList();
  }
}
