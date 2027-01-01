import 'package:material_ui/material_ui.dart';
import '../models/repair_models.dart';
import '../state/app_state.dart';
import '../widgets/viewer_3d_widget.dart';

class Diagram3DScreen extends StatefulWidget {
  final AppState appState;

  const Diagram3DScreen({super.key, required this.appState});

  @override
  State<Diagram3DScreen> createState() => _Diagram3DScreenState();
}

class _Diagram3DScreenState extends State<Diagram3DScreen> {
  bool _transparent = true;
  bool _showLabels = false;
  bool _labelsInitialized = false;
  bool _animateEffects = true;
  double _explode = 0.0;
  double _zoom = 1.05;
  int _resetSignal = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_labelsInitialized) {
      _labelsInitialized = true;
      _showLabels = MediaQuery.of(context).size.width >= 640;
    }
  }

  String? _lastIssueId;
  bool _matchConfirmed = false;
  bool _showMismatchOptions = false;
  int _correctionAttempts = 0;
  String? _stepsDoneAnswer; // 'yes' | 'no'

  static const List<String> _quickFixes = [
    'Είναι πιο αριστερά / δεξιά',
    'Έχει κι άλλο σωλήνα / καλώδιο',
    'Λείπει ένα κομμάτι',
    'Είναι πιο μικρό / μεγάλο',
    'Το πρόβλημα είναι σε άλλο σημείο',
  ];

  void _syncIssueState(String issueId) {
    if (_lastIssueId != issueId) {
      _lastIssueId = issueId;
      _matchConfirmed = false;
      _showMismatchOptions = false;
      _correctionAttempts = 0;
      _stepsDoneAnswer = null;
      _explode = 0.0;
    }
  }

  void _openCorrectionSheet(BuildContext context, RepairIssue issue, {PartInfo? targetPart}) {
    final ctrl = TextEditingController();
    final selectedChips = <String>{};

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        final cs = Theme.of(sheetCtx).colorScheme;
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                6,
                18,
                MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      targetPart != null
                          ? 'Τι θέλεις να αλλάξουμε στο «${targetPart.name}»;'
                          : 'Πες μου με απλά λόγια τι να αλλάξω:',
                      style: Theme.of(sheetCtx).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: _quickFixes.map((label) {
                        final isSel = selectedChips.contains(label);
                        return FilterChip(
                          label: Text(label, style: const TextStyle(fontSize: 12)),
                          selected: isSel,
                          onSelected: (v) {
                            setSheetState(() {
                              if (v) {
                                selectedChips.add(label);
                              } else {
                                selectedChips.remove(label);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: ctrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'π.χ. το πλαστικό κλιπ είναι πιο πάνω, έχει δύο βίδες…',
                        filled: true,
                        fillColor: cs.surfaceContainerHighest.withValues(alpha: 0.45),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: cs.outlineVariant),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                        onPressed: () {
                          final note = ctrl.text.trim();
                          final pieces = <String>[
                            if (targetPart != null) 'Αλλαγή στο «${targetPart.name}»',
                            ...selectedChips,
                            if (note.isNotEmpty) note,
                          ];
                          final correctionText = pieces.isEmpty
                              ? 'Το σχήμα για «${issue.title}» θέλει μια αλλαγή — ας το ξαναδούμε μαζί.'
                              : 'Διόρθωση για «${issue.title}»: ${pieces.join(', ')}.';
                          Navigator.pop(sheetCtx);
                          setState(() {
                            _correctionAttempts++;
                          });
                          if (_correctionAttempts >= 2) {
                            setState(() => _showMismatchOptions = true);
                          } else {
                            widget.appState.submitFreeText(correctionText);
                            widget.appState.setTab(1);
                          }
                        },
                        icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                        label: const Text('Διόρθωσε το σχήμα'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          widget.appState.setTab(1);
                        },
                        icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                        label: const Text('Πίσω στη συζήτηση'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(ctrl.dispose);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final state = widget.appState;
    final issue = state.currentIssue;
    _syncIssueState(issue.id);

    final fault = state.currentFault;
    final part = issue.parts[state.selectedPartId] ?? issue.parts.values.first;
    final doneSet = state.completedStepsForCurrent();
    final isWide = MediaQuery.of(context).size.width >= 900;
    final allStepsDone = fault.steps.isNotEmpty && doneSet.length >= fault.steps.length;

    final viewerCard = Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Safety Banner inside 3D view
          if (fault.isSafetyOnly)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              color: (fault.isHighRisk ? const Color(0xFFB83227) : const Color(0xFFB76E00))
                  .withValues(alpha: fault.isHighRisk ? 0.12 : 0.13),
              child: Row(
                children: [
                  Icon(
                    fault.isHighRisk ? Icons.dangerous_rounded : Icons.warning_amber_rounded,
                    size: 18,
                    color: fault.isHighRisk ? const Color(0xFFB83227) : const Color(0xFFB76E00),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Μην το ανοίξεις μόνος σου — στο δείχνουμε μόνο για να ξέρεις τι να δείξεις στον τεχνικό',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  TextButton(
                    onPressed: () => state.setTab(3),
                    child: const Text('Βρες τεχνικό', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),

          // Honesty strip for dynamic 3D shapes
          if (issue.isDynamic)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              color: cs.primaryContainer.withValues(alpha: 0.55),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, size: 16, color: cs.onPrimaryContainer),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Πρόχειρο σχήμα με βάση όσα μου είπες. Αν κάτι δεν μοιάζει με αυτό που βλέπεις μπροστά σου, πες μου να το αλλάξω!',
                      style: TextStyle(fontSize: 11.5, color: cs.onPrimaryContainer),
                    ),
                  ),
                ],
              ),
            ),

          // Clean Title Header ABOVE the 3D canvas (never obstructs the model)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            decoration: BoxDecoration(
              color: cs.surface,
              border: Border(bottom: BorderSide(color: cs.outlineVariant)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (issue.isDynamic) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Φτιάχτηκε για σένα',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: cs.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
                Text(
                  issue.title,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, height: 1.3),
                ),
                const SizedBox(height: 4),
                Text(
                  'Γύρισέ το με το δάχτυλο · Πάτα ένα σημείο για λεπτομέρειες',
                  style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant, height: 1.35),
                ),
              ],
            ),
          ),

          // Open, Unobstructed 3D Canvas
          SizedBox(
            height: isWide ? 470 : 360,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Viewer3DWidget(
                    issue: issue,
                    fault: fault,
                    selectedPartId: state.selectedPartId,
                    transparent: _transparent,
                    showLabels: _showLabels,
                    animateEffects: _animateEffects,
                    explodeFactor: fault.isSafetyOnly ? 0 : _explode,
                    zoom: _zoom,
                    resetSignal: _resetSignal,
                    onSelectPart: state.selectPart,
                  ),
                ),

                // Compact translucent camera controls at top-right edge only
                Positioned(
                  top: 12,
                  right: 12,
                  child: Column(
                    children: [
                      _camBtn(Icons.add_rounded, 'Πιο κοντά', () {
                        setState(() => _zoom = (_zoom + 0.14).clamp(0.65, 1.75));
                      }),
                      const SizedBox(height: 6),
                      _camBtn(Icons.remove_rounded, 'Πιο μακριά', () {
                        setState(() => _zoom = (_zoom - 0.14).clamp(0.65, 1.75));
                      }),
                      const SizedBox(height: 6),
                      _camBtn(Icons.refresh_rounded, 'Όπως στην αρχή', () {
                        setState(() {
                          _zoom = 1.05;
                          _resetSignal++;
                        });
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Active Part Details Card BELOW the 3D canvas (spacious & readable)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              border: Border(top: BorderSide(color: cs.outlineVariant)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            part.name,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, height: 1.3),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            part.role,
                            style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant, height: 1.45),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: fault.focusParts.contains(part.id)
                            ? (fault.isHighRisk
                                    ? const Color(0xFFB83227)
                                    : const Color(0xFFEA580C))
                                .withValues(alpha: 0.14)
                            : const Color(0xFF1F7A5A).withValues(alpha: 0.11),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        fault.focusParts.contains(part.id)
                            ? (fault.isSafetyOnly ? 'Θέλει έλεγχο' : 'Εδώ είναι το θέμα')
                            : 'Εντάξει',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                if (issue.isDynamic) ...[
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () => _openCorrectionSheet(context, issue, targetPart: part),
                    child: Text(
                      'Δεν είναι έτσι αυτό το κομμάτι;',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: cs.primary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Controls strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: cs.outlineVariant)),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: 6,
                  children: [
                    FilterChip(
                      avatar: const Icon(Icons.layers_outlined, size: 16),
                      label: const Text('Δες μέσα', style: TextStyle(fontSize: 12)),
                      selected: _transparent,
                      onSelected: (v) => setState(() => _transparent = v),
                    ),
                    FilterChip(
                      avatar: const Icon(Icons.label_outline_rounded, size: 16),
                      label: const Text('Ονόματα', style: TextStyle(fontSize: 12)),
                      selected: _showLabels,
                      onSelected: (v) => setState(() => _showLabels = v),
                    ),
                    FilterChip(
                      avatar: const Icon(Icons.play_circle_outline_rounded, size: 16),
                      label: const Text('Κίνηση', style: TextStyle(fontSize: 12)),
                      selected: _animateEffects,
                      onSelected: (v) => setState(() => _animateEffects = v),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Opacity(
                      opacity: fault.isSafetyOnly ? 0.45 : 1,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Χώρισε τα κομμάτια:', style: TextStyle(fontSize: 12)),
                          SizedBox(
                            width: 116,
                            child: Slider(
                              value: fault.isSafetyOnly ? 0 : _explode,
                              onChanged: fault.isSafetyOnly ? null : (v) => setState(() => _explode = v),
                            ),
                          ),
                          Text(
                            (fault.isSafetyOnly ? 0 : _explode) > 0.35 ? 'Ανοιχτά' : 'Κλειστά',
                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    if (fault.isSafetyOnly)
                      Text(
                        'Κλειδωμένο για τη δική σου ασφάλεια',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: fault.isHighRisk ? const Color(0xFFB83227) : const Color(0xFFB76E00),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Part selector chips
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: cs.surfaceContainerHighest.withValues(alpha: 0.35),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: issue.parts.values.map((p) {
                  final sel = p.id == state.selectedPartId;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(p.name, style: const TextStyle(fontSize: 11.5)),
                      selected: sel,
                      onSelected: (_) => state.selectPart(p.id),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );

    // Feedback card for dynamic 3D shapes (Elena's UX flow)
    final dynamicFeedbackCard = issue.isDynamic
        ? Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: _matchConfirmed
                ? Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: const Color(0xFF1F7A5A), size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Τέλεια! Τώρα δες ήρεμα τα βήματα και τις συμβουλές ασφαλείας.',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  )
                : (_showMismatchOptions || _correctionAttempts >= 2)
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Ειλικρινά, δεν θέλω να σε μπερδέψω με λάθος σχέδιο.',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Μερικά προβλήματα φαίνονται πολύ καλύτερα από κοντά. Θέλεις να κρατήσω την περιγραφή σου και να σε βοηθήσω να βρεις έναν τεχνικό κοντά σου;',
                            style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant, height: 1.35),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: () => state.setTab(3),
                                icon: const Icon(Icons.location_on_rounded, size: 17),
                                label: const Text('Βρες τεχνικό (στείλε την περιγραφή μου)'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => state.setTab(1),
                                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
                                label: const Text('Πίσω στη συζήτηση'),
                              ),
                            ],
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Μοιάζει με αυτό που βλέπεις μπροστά σου;',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.tonalIcon(
                                onPressed: () => setState(() => _matchConfirmed = true),
                                icon: const Icon(Icons.thumb_up_alt_outlined, size: 17),
                                label: const Text('Ναι, έτσι είναι!'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _openCorrectionSheet(context, issue),
                                icon: const Icon(Icons.edit_outlined, size: 17),
                                label: const Text('Σχεδόν — θέλει μια αλλαγή'),
                              ),
                              TextButton.icon(
                                onPressed: () => setState(() => _showMismatchOptions = true),
                                icon: const Icon(Icons.refresh_rounded, size: 17),
                                label: const Text('Όχι, είναι αλλιώς'),
                              ),
                            ],
                          ),
                        ],
                      ),
          )
        : null;

    final stepsPanel = Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fault.isSafetyOnly ? 'Πρώτα η ασφάλεια' : 'Μπορείς να το φτιάξεις μόνος σου',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: fault.isSafetyOnly
                              ? (fault.isHighRisk ? const Color(0xFFB83227) : const Color(0xFFB76E00))
                              : const Color(0xFF1F7A5A),
                        ),
                      ),
                      Text(
                        fault.title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                Text(
                  'Έκανες ${doneSet.length} από ${fault.steps.length}',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              fault.description,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontSize: 13.5,
                    height: 1.5,
                  ),
            ),
            const SizedBox(height: 14),
            ...List.generate(fault.steps.length, (i) {
              final checked = doneSet.contains(i);
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: checked,
                  onChanged: (_) => state.toggleStep(i),
                  title: Text(
                    '${i + 1}. ${fault.steps[i]}',
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.48,
                      decoration: checked ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
              );
            }),
            if (allStepsDone && !fault.isSafetyOnly) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F7A5A).withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Μπράβο! Τα έκανες όλα. Σταμάτησε το πρόβλημα;',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    if (_stepsDoneAnswer == 'yes')
                      const Text('Τέλεια! Χαίρομαι που λύθηκε εύκολα.', style: TextStyle(fontSize: 12))
                    else if (_stepsDoneAnswer == 'no')
                      const Text('Κανένα πρόβλημα — καλύτερα να ρίξει μια ματιά ένας τεχνικός.', style: TextStyle(fontSize: 12))
                    else
                      Wrap(
                        spacing: 8,
                        children: [
                          FilledButton.tonal(
                            onPressed: () => setState(() => _stepsDoneAnswer = 'yes'),
                            child: const Text('Ναι, έφτιαξε!', style: TextStyle(fontSize: 12)),
                          ),
                          OutlinedButton(
                            onPressed: () => setState(() => _stepsDoneAnswer = 'no'),
                            child: const Text('Όχι ακόμα', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: (fault.isSafetyOnly
                        ? (fault.isHighRisk ? const Color(0xFFB83227) : const Color(0xFFB76E00))
                        : cs.primary)
                    .withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${fault.isSafetyOnly ? "⚠️ Για να είσαι ασφαλής: " : "💡 Μικρό μυστικό: "}${fault.safetyNote}',
                style: const TextStyle(fontSize: 12, height: 1.35),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => state.setTab(3),
                style: FilledButton.styleFrom(
                  backgroundColor: fault.isHighRisk ? const Color(0xFFB83227) : cs.secondary,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.location_on_rounded, size: 18),
                label: Text('Βρες ${fault.proType} κοντά σου'),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: () => state.setTab(1),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                label: const Text('Πίσω στη συζήτηση'),
              ),
            ),
          ],
        ),
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Scenario Switcher
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: issue.faults.values.map((f) {
              final active = f.id == fault.id;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  avatar: f.isSafetyOnly
                      ? const Icon(Icons.warning_amber_rounded, size: 16)
                      : null,
                  label: Text(f.shortTitle, style: const TextStyle(fontSize: 12)),
                  selected: active,
                  onSelected: (_) {
                    setState(() => _explode = 0);
                    state.selectFault(f.id);
                  },
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),

        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 7,
                child: Column(
                  children: [
                    viewerCard,
                    ?dynamicFeedbackCard,
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(flex: 4, child: stepsPanel),
            ],
          )
        else ...[
          viewerCard,
          ?dynamicFeedbackCard,
          const SizedBox(height: 14),
          stepsPanel,
        ],
      ],
    );
  }

  Widget _camBtn(IconData icon, String tooltip, VoidCallback onTap) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface.withValues(alpha: 0.92),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: IconButton(
        visualDensity: VisualDensity.compact,
        iconSize: 18,
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon),
      ),
    );
  }
}
