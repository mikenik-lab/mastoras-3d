import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, ThemeMode;
import 'package:mastoras_3d/data/repair_catalog.dart';
import 'package:mastoras_3d/main.dart';
import 'package:mastoras_3d/models/repair_models.dart';
import 'package:mastoras_3d/services/diagnosis_matcher.dart';
import 'package:mastoras_3d/services/learning_queue_service.dart';
import 'package:mastoras_3d/services/question_log_service.dart';
import 'package:mastoras_3d/services/realtime_3d_generator.dart';
import 'package:mastoras_3d/state/app_state.dart';

void main() {
  testWidgets('Mastoras3D renders home and navigates tabs', (WidgetTester tester) async {
    await tester.pumpWidget(const Mastoras3DApp());
    await tester.pump();

    // First-time safety & privacy gate appears first
    expect(find.text('Help Home'), findsOneWidget);
    expect(find.text('Πριν ξεκινήσουμε'), findsOneWidget);
    await tester.ensureVisible(find.text('Κατάλαβα και συμφωνώ'));
    await tester.tap(find.text('Κατάλαβα και συμφωνώ'));
    await tester.pump();

    expect(find.text('Μην αγχώνεσαι — τι σου έτυχε σήμερα;'), findsOneWidget);
    expect(find.text('Υδραυλικά'), findsOneWidget);
    expect(find.text('Ηλεκτρολογικά'), findsOneWidget);
    expect(find.text('Αυτοκίνητο'), findsOneWidget);

    // Switch to Chat tab
    await tester.tap(find.text('Chat'));
    await tester.pump();
    expect(find.text('Νέα συζήτηση'), findsOneWidget);
    expect(find.text('Αυτοματοποιημένος βοηθός · δεν αντικαθιστά αδειούχο τεχνικό'), findsOneWidget);

    // Switch to 3D tab
    await tester.tap(find.text('3D Οδηγός'));
    await tester.pump();
    expect(find.text('Δες μέσα'), findsOneWidget);
    expect(find.text('Ονόματα'), findsOneWidget);
    expect(find.text('Κίνηση'), findsOneWidget);

    // Switch to Technicians tab and verify honest demo notice
    await tester.tap(find.text('Τεχνικοί'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Τεχνικοί κοντά σου'), findsOneWidget);
    expect(find.textContaining('Δοκιμαστική έκδοση: τα ονόματα'), findsOneWidget);
  });

  testWidgets('Dynamic 3D view shows Elena trust badge and feedback buttons', (WidgetTester tester) async {
    await tester.pumpWidget(const Mastoras3DApp());
    await tester.pump();
    await tester.ensureVisible(find.text('Κατάλαβα και συμφωνώ'));
    await tester.tap(find.text('Κατάλαβα και συμφωνώ'));
    await tester.pump();

    // Enter an out-of-catalog issue to trigger dynamic 3D generation
    await tester.enterText(find.byType(EditableText).first, 'έσπασε η κρεμάστρα στον τοίχο');
    await tester.pump();
    await tester.tap(find.byTooltip('Πάμε να το δούμε'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // We are in Chat tab — check warm assistant header & scroll to dynamic card
    expect(find.text('Ο Μάστοράς σου'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Φτιάχτηκε για σένα'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Φτιάχτηκε για σένα'), findsWidgets);

    // Navigate to 3D tab and verify badge + feedback card
    await tester.tap(find.text('3D Οδηγός'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Φτιάχτηκε για σένα'), findsWidgets);
    expect(find.text('Κλειδωμένο για τη δική σου ασφάλεια'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Μοιάζει με αυτό που βλέπεις μπροστά σου;'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(find.text('Μοιάζει με αυτό που βλέπεις μπροστά σου;'), findsOneWidget);
    expect(find.text('Ναι, έτσι είναι!'), findsOneWidget);
    expect(find.text('Σχεδόν — θέλει μια αλλαγή'), findsOneWidget);
    expect(find.text('Όχι, είναι αλλιώς'), findsOneWidget);
  });

  test('Greek DiagnosisMatcher maps everyday descriptions accurately', () {
    final cistern = DiagnosisMatcher.findBestMatch('Τρέχει νερό στο καζανάκι και φταίει η τσιμούχα');
    expect(cistern?.issue.id, 'cistern');
    expect(cistern?.directFaultId, 'bell_gasket');

    final breaker = DiagnosisMatcher.findBestMatch('έπεσε το ρελέ και μυρίζει καμένο');
    expect(breaker?.issue.id, 'breaker_panel');
    expect(breaker?.directFaultId, 'electric_danger');

    final outletSpark = DiagnosisMatcher.findBestMatch('η πριζα κανει σπινθηρας');
    expect(outletSpark?.issue.id, 'dead_outlet');
    expect(outletSpark?.directFaultId, 'outlet_danger');

    final outletBurnt = DiagnosisMatcher.findBestMatch('πριζα μαυρισμενη καμενη βρεγμενη');
    expect(outletBurnt?.issue.id, 'dead_outlet');
    expect(outletBurnt?.directFaultId, 'outlet_danger');

    final battery = DiagnosisMatcher.findBestMatch('δεν παίρνει μπροστά το αμάξι μπαταρία');
    expect(battery?.issue.id, 'car_battery');
  });

  test('Sofia safety VETO fixes are enforced across repair catalog', () {
    // 1. HVAC category is medium safety level
    expect(RepairCatalog.categoryById('hvac').safetyLevel, SafetyLevel.medium);

    // 2. bleed_radiator closes boiler/heating in step 1
    final bleed = RepairCatalog.issueById('radiator_air').faults['bleed_radiator']!;
    expect(bleed.steps.first, contains('λέβητα'));

    // 3. overload_reset specifies different circuit/line and dry floor/shoes
    final overload = RepairCatalog.issueById('breaker_panel').faults['overload_reset']!;
    expect(overload.steps.join(' '), contains('διαφορετική γραμμή'));
    expect(overload.steps.join(' '), contains('στεγνό πάτωμα'));

    // 4. rcd_trip handles water heater via bipolar switch (not plug), warns on Test (T), and keeps test_btn in lookParts
    final rcd = RepairCatalog.issueById('breaker_panel').faults['rcd_trip']!;
    expect(rcd.steps.join(' '), contains('διπολικό διακόπτη'));
    expect(rcd.steps.join(' '), contains('Test (T)'));
    expect(rcd.focusParts, isNot(contains('test_btn')));
    expect(rcd.lookParts, contains('test_btn'));

    // 5. dead_outlet asks for visual check before trying another device and avoids breaker panel scene
    final outlet = RepairCatalog.issueById('dead_outlet');
    expect(outlet.nodes['check']!.question, contains('ΟΠΤΙΚΑ'));
    expect(outlet.sceneType, isNot(SceneType.breakerPanel));

    // 6. electric_danger includes 199/112 and never use water
    final electricDanger = RepairCatalog.issueById('breaker_panel').faults['electric_danger']!;
    expect(electricDanger.safetyNote, contains('199'));
    expect(electricDanger.safetyNote, contains('112'));
    expect(electricDanger.safetyNote, contains('ΠΟΤΕ νερό'));

    // 7. jump_start warnings
    final jumpStart = RepairCatalog.issueById('car_battery').faults['jump_start']!;
    final jumpAll = '${jumpStart.steps.join(' ')} ${jumpStart.safetyNote}';
    expect(jumpAll, contains('υδρογόνο'));
    expect(jumpAll, contains('12V'));
    expect(jumpAll, contains('ανεμιστήρα'));
    expect(jumpAll, contains('υβριδικά'));
    expect(jumpAll, contains('ΑΝΤΙΣΤΡΟΦΗ σειρά'));

    // 8. change_spare warnings
    final spare = RepairCatalog.issueById('car_wheel').faults['change_spare']!;
    final spareAll = '${spare.steps.join(' ')} ${spare.safetyNote}';
    expect(spareAll, contains('κάτω από αυτοκίνητο'));
    expect(spareAll, contains('τάκους'));
    expect(spareAll, contains('επιβάτες'));
    expect(spareAll, contains('ανακλαστικό γιλέκο'));
    expect(spareAll, contains('50–100 χλμ'));

    // 9. plumbing safety notes replace purchase tips and warn about water + electricity
    final overflowScrew = RepairCatalog.issueById('cistern').faults['overflow_screw']!;
    expect(overflowScrew.safetyNote, contains('πρίζες'));
    final bellGasket = RepairCatalog.issueById('cistern').faults['bell_gasket']!;
    expect(bellGasket.safetyNote, contains('χλωρίνη'));

    // 10. pump_filter warns about hot water & sharp objects
    final pump = RepairCatalog.issueById('washing_machine').faults['pump_filter']!;
    expect(pump.safetyNote, contains('60–90°C'));
    expect(pump.safetyNote, contains('αιχμηρά'));

    // 11. washer_uncertain is high risk due to burning smell
    final washerUncertain = RepairCatalog.issueById('washing_machine').faults['washer_uncertain']!;
    expect(washerUncertain.isHighRisk, isTrue);

    // 12. fridge_seal unplugs in step 1
    final fridgeSeal = RepairCatalog.issueById('fridge_cooling').faults['fridge_seal']!;
    expect(fridgeSeal.steps.first, contains('πρίζα'));
  });

  test('Realtime3DGenerator enforces fail-safe red card on mixed hazards and fire/smoke without photo', () {
    // Mixed smoke + water heater
    final smokeHeater = Realtime3DGenerator.generate('βγάζει καπνό ο θερμοσίφωνας');
    final smokeFault = smokeHeater.issue.faults[smokeHeater.faultId]!;
    expect(smokeFault.isHighRisk, isTrue);
    expect(smokeFault.isSafetyOnly, isTrue);
    expect(smokeFault.effectMode, EffectMode.none);
    final smokeAll =
        '${smokeHeater.warmReply} ${smokeFault.description} ${smokeFault.steps.join(' ')} ${smokeFault.tools.join(' ')} ${smokeFault.safetyNote}';
    expect(smokeAll, contains('199'));
    expect(smokeAll, contains('112'));
    expect(smokeAll, contains('166'));
    expect(smokeAll, contains('ΠΟΤΕ'));
    expect(smokeAll.toLowerCase(), isNot(contains('φωτογραφ')));

    // Mixed electric + bathtub
    final bathElectric = Realtime3DGenerator.generate('ρεύμα στη μπανιέρα');
    final bathFault = bathElectric.issue.faults[bathElectric.faultId]!;
    expect(bathFault.isHighRisk, isTrue);
    expect(bathFault.isSafetyOnly, isTrue);
    expect(bathFault.effectMode, EffectMode.electricTrip);

    // Mixed brakes + bicycle chain
    final brakesBike = Realtime3DGenerator.generate('φρένα και αλυσίδα ποδηλάτου');
    final brakesFault = brakesBike.issue.faults[brakesBike.faultId]!;
    expect(brakesFault.isHighRisk, isTrue);
    expect(brakesFault.isSafetyOnly, isTrue);
    expect(brakesFault.effectMode, EffectMode.none);

    // Roof uses EffectMode.none
    final roof = Realtime3DGenerator.generate('σπασμένα κεραμίδια στη στέγη');
    final roofFault = roof.issue.faults[roof.faultId]!;
    expect(roofFault.isHighRisk, isTrue);
    expect(roofFault.effectMode, EffectMode.none);

    // Dynamic radiator asks to turn off heating/boiler first
    final radiator = Realtime3DGenerator.generate('στάζει καλοριφέρ στον τοίχο');
    final radFault = radiator.issue.faults[radiator.faultId]!;
    expect(radFault.steps.first, contains('λέβητα'));
  });

  test('Realtime3DGenerator creates valid dynamic 3D models and safe alerts', () {
    final knob = Realtime3DGenerator.generate('έσπασε το πόμολο');
    expect(knob.issue.sceneType, SceneType.dynamic);
    expect(knob.issue.isDynamic, isTrue);
    expect(knob.issue.dynamicParts.length, inInclusiveRange(4, 7));
    expect(knob.issue.parts.length, knob.issue.dynamicParts.length);
    final knobFault = knob.issue.faults[knob.faultId]!;
    expect(knobFault.isHighRisk, isFalse);
    expect(knobFault.isUncertain, isTrue);
    expect(knobFault.isSafetyOnly, isTrue);
    expect(knob.warmReply, contains('Μην αγχώνεσαι'));

    final gas = Realtime3DGenerator.generate('μυρίζει υγραέριο στην κουζίνα');
    expect(gas.issue.sceneType, SceneType.dynamic);
    expect(gas.issue.dynamicParts.length, inInclusiveRange(4, 7));
    final gasFault = gas.issue.faults[gas.faultId]!;
    expect(gasFault.isHighRisk, isTrue);
    expect(gasFault.isSafetyOnly, isTrue);
    expect(gasFault.proType, contains('Αερίου'));
    expect(gasFault.safetyNote, contains('199'));
    expect(gasFault.safetyNote, contains('112'));

    // Round-trip JSON blueprint compatibility for future AI API hook
    final json = gas.blueprint.toJson();
    final rebuilt = Realtime3DGenerator.generateFromJson(json);
    expect(rebuilt.issue.sceneType, SceneType.dynamic);
    expect(rebuilt.issue.dynamicParts.length, gas.issue.dynamicParts.length);
    expect(rebuilt.issue.faults[rebuilt.faultId]!.isHighRisk, isTrue);

    // Ensure AppState routes gas & out-of-catalog objects to dynamic 3D instead of loose catalog matches
    final state = AppState();
    state.submitFreeText('μυρίζει υγραέριο στην κουζίνα');
    expect(state.currentIssue.sceneType, SceneType.dynamic);
    expect(state.currentFault.isHighRisk, isTrue);

    state.submitFreeText('θερμοσίφωνας στάζει');
    expect(state.currentIssue.sceneType, SceneType.dynamic);
    expect(state.currentIssue.title, contains('Θερμοσίφωνας'));
    expect(state.currentIssue.dynamicParts.length, inInclusiveRange(4, 7));

    state.submitFreeText('αλυσίδα ποδηλάτου');
    expect(state.currentIssue.sceneType, SceneType.dynamic);
    expect(state.currentIssue.dynamicParts.length, inInclusiveRange(4, 7));
  });

  test('Snow chains guide matches car queries with typos, keeps bike chain separate, and supports live follow-ups', () {
    // 1. Typo "μοπυ" + snow chains matches automotive snow_chains (NOT bicycle chain!)
    final match = DiagnosisMatcher.findBestMatch('Θέλω να βάλω αλυσίδες χιονιού στο αυτοκίνητο μοπυ');
    expect(match?.issue.id, 'snow_chains');
    expect(match?.issue.categoryId, 'automotive');

    final state = AppState();
    state.submitFreeText('Θέλω να βάλω αλυσίδες χιονιού στο αυτοκίνητο μοπυ');
    expect(state.currentIssue.id, 'snow_chains');
    expect(state.currentIssue.title, isNot(contains('ποδηλάτου')));
    expect(state.currentIssue.dynamicParts.length, 7);
    expect(state.selectedProType, contains('Μηχανικός'));

    // Mandatory safety rules exist across snow chain faults
    for (final fault in state.currentIssue.faults.values) {
      final combined = '${fault.steps.join(' ')} ${fault.safetyNote}';
      expect(combined, contains('ΠΟΤΕ'));
      expect(combined, contains('50–100μ'));
      expect(combined, contains('άσφαλτο'));
      expect(combined, contains('112'));
    }

    // 2. Follow-up questions give specific, distinct answers without repeating the greeting
    final initialCount = state.chatEntries.length;
    state.submitFreeText('πόσο γρήγορα μπορώ να πάω;');
    expect(state.currentIssue.id, 'snow_chains');
    expect(state.chatEntries.length, initialCount + 2);
    final speedReply = state.chatEntries.last.text;
    expect(speedReply, contains('40–50'));
    expect(state.chatEntries.last.options, isNull);

    state.submitFreeText('να βάλω και στις 4 ρόδες;');
    expect(state.currentIssue.id, 'snow_chains');
    final wheelsReply = state.chatEntries.last.text;
    expect(wheelsReply, contains('κινητήριους τροχούς'));
    expect(wheelsReply, contains('4×4'));
    expect(wheelsReply, isNot(equals(speedReply)));

    // 3. Direct snow socks & bike chain still work properly
    final socksMatch = DiagnosisMatcher.findBestMatch('χιονοκουβέρτες για το αυτοκίνητο');
    expect(socksMatch?.issue.id, 'snow_chains');
    expect(socksMatch?.directFaultId, 'snow_socks');

    state.submitFreeText('έπεσε η αλυσίδα του ποδηλάτου');
    expect(state.currentIssue.sceneType, SceneType.dynamic);
    expect(state.currentIssue.title, contains('Αλυσίδα ποδηλάτου'));
  });

  testWidgets('Default theme is Light Mode with Black & Safety Orange palette', (WidgetTester tester) async {
    await tester.pumpWidget(const Mastoras3DApp());
    await tester.pump();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.light);
    expect(app.theme?.colorScheme.primary, const Color(0xFF111111));
    expect(app.theme?.colorScheme.primaryContainer, const Color(0xFFE5E7EB));
    expect(app.theme?.colorScheme.onPrimaryContainer, const Color(0xFF111111));
    expect(app.theme?.colorScheme.secondary, const Color(0xFFEA580C));
    expect(app.theme?.scaffoldBackgroundColor, const Color(0xFFF8FAFC));
    expect(app.theme?.appBarTheme.backgroundColor, const Color(0xFF111111));
    expect(app.theme?.appBarTheme.foregroundColor, const Color(0xFFFFFFFF));

    // Dark mode identity check
    expect(app.darkTheme?.scaffoldBackgroundColor, const Color(0xFF0F172A));
    expect(app.darkTheme?.colorScheme.primary, const Color(0xFFF8FAFC));
    expect(app.darkTheme?.colorScheme.secondary, const Color(0xFFF97316));
  });

  test('Wardrobe knob official guide matches everyday Greek queries and has 6 3D parts', () {
    final match = DiagnosisMatcher.findBestMatch('έσπασε το πόμολο της ντουλάπας');
    expect(match?.issue.id, 'wardrobe_knob');
    expect(match?.issue.categoryId, 'home_general');
    expect(match?.issue.dynamicParts.length, 6);
    expect(match?.issue.faults.length, 4);
    for (final fault in match!.issue.faults.values) {
      expect(fault.safetyNote.trim(), isNotEmpty);
    }

    final loose = DiagnosisMatcher.findBestMatch('κουνιέται το πόμολο');
    expect(loose?.issue.id, 'wardrobe_knob');
  });

  test('Oven official guide matches everyday Greek queries and enforces fire/electric safety', () {
    final noHeat = DiagnosisMatcher.findBestMatch('δεν ζεσταίνει ο φούρνος');
    expect(noHeat?.issue.id, 'oven_repair');
    expect(noHeat?.issue.categoryId, 'appliances');
    expect(noHeat?.directFaultId, 'oven_no_heat');
    expect(noHeat?.issue.dynamicParts.length, 7);
    expect(noHeat?.issue.faults.length, 5);
    for (final fault in noHeat!.issue.faults.values) {
      expect(fault.safetyNote.trim(), isNotEmpty);
    }

    final smoke = DiagnosisMatcher.findBestMatch('ο φούρνος βγάζει καπνό και σπινθήρες');
    expect(smoke?.issue.id, 'oven_repair');
    expect(smoke?.directFaultId, 'oven_danger');
    final danger = smoke!.issue.faults['oven_danger']!;
    expect(danger.isHighRisk, isTrue);
    expect(danger.safetyNote, contains('199'));
    expect(danger.safetyNote, contains('112'));
    expect(danger.safetyNote, contains('166'));
    expect(danger.safetyNote, contains('ΠΟΤΕ νερό'));

    final bulb = DiagnosisMatcher.findBestMatch('κάηκε το λαμπάκι του φούρνου');
    expect(bulb?.issue.id, 'oven_repair');
    expect(bulb?.directFaultId, 'oven_light_bulb');
    expect(bulb!.issue.faults['oven_light_bulb']!.steps.first, contains('ΚΑΤΕΒΑΣΕ ΠΡΩΤΑ'));

    // Ensure gas leak in kitchen still stays a separate high-risk query (not hijacked by oven)
    final gas = DiagnosisMatcher.findBestMatch('μυρίζει υγραέριο στην κουζίνα');
    expect(gas?.issue.id, isNot('oven_repair'));
  });

  test('Unknown problems are auto-queued as private drafts without duplicates', () {
    final appState = AppState();
    expect(appState.themeMode, ThemeMode.light);
    expect(appState.learningQueue, isEmpty);

    appState.submitFreeText('έσπασε η κρεμάστρα στον τοίχο');
    expect(appState.learningQueue.length, 1);
    final draft = appState.learningQueue.first;
    expect(draft, isA<PendingLearningItem>());
    expect(draft.userQuery, 'έσπασε η κρεμάστρα στον τοίχο');
    expect(draft.status, 'private_draft');
    expect(appState.hasLearningDraftForIssue(draft.id), isTrue);

    // Submitting the same unknown query again should NOT create a duplicate
    appState.submitFreeText('έσπασε η κρεμάστρα στον τοίχο');
    expect(appState.learningQueue.length, 1);
  });

  testWidgets('Chat shows private draft notice and Home lists private drafts', (WidgetTester tester) async {
    await tester.pumpWidget(const Mastoras3DApp());
    await tester.pump();
    await tester.ensureVisible(find.text('Κατάλαβα και συμφωνώ'));
    await tester.tap(find.text('Κατάλαβα και συμφωνώ'));
    await tester.pump();

    await tester.enterText(find.byType(EditableText).first, 'έσπασε η κρεμάστρα στον τοίχο');
    await tester.pump();
    await tester.tap(find.byTooltip('Πάμε να το δούμε'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.scrollUntilVisible(
      find.text(
        'Το πρόσθεσα ήδη ως ιδιωτικό προσχέδιο. Η ομάδα μας θα το ελέγξει και θα ζητήσει άδεια από τον διαχειριστή πριν γίνει δημόσιο.',
      ),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text(
        'Το πρόσθεσα ήδη ως ιδιωτικό προσχέδιο. Η ομάδα μας θα το ελέγξει και θα ζητήσει άδεια από τον διαχειριστή πριν γίνει δημόσιο.',
      ),
      findsOneWidget,
    );

    // Go back to Home and verify the private drafts section appears
    await tester.tap(find.text('Αρχική'));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Νέα θέματα που προστέθηκαν (Ιδιωτικά)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Νέα θέματα που προστέθηκαν (Ιδιωτικά)'), findsOneWidget);
  });

  test('All user questions (known and unknown) are archived and exportable as JSON', () {
    final appState = AppState();
    appState.submitFreeText('Θέλω να βάλω αλυσίδες χιονιού στο αυτοκίνητο');
    appState.submitFreeText('έσπασε η κρεμάστρα στον τοίχο');

    expect(appState.questionLog.length, 2);
    expect(appState.questionLog.any((q) => q.wasUnknown), isTrue);
    expect(appState.questionLog.any((q) => !q.wasUnknown), isTrue);

    final jsonText = appState.exportQuestionsJson();
    expect(jsonText, contains('αλυσίδες χιονιού'));
    expect(jsonText, contains('κρεμάστρα στον τοίχο'));

    final fields = QuestionLogService.toFormFields(appState.questionLog.first);
    expect(fields['form-name'], 'help-home-questions');
    expect(fields['bot-field'], isEmpty);
    expect(fields['text'], 'έσπασε η κρεμάστρα στον τοίχο');
    expect(fields['wasUnknown'], 'true');
    final encoded = QuestionLogService.encodeFormBody(fields);
    expect(encoded, contains('form-name=help-home-questions'));
    expect(encoded, contains('wasUnknown=true'));
  });
}
