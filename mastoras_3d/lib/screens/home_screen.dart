import 'package:material_ui/material_ui.dart';
import '../data/repair_catalog.dart';
import '../models/repair_models.dart';
import '../services/diagnosis_matcher.dart';
import '../services/voice_photo_service.dart';
import '../state/app_state.dart';

class HomeScreen extends StatefulWidget {
  final AppState appState;
  final VoicePhotoService voicePhotoService;

  const HomeScreen({
    super.key,
    required this.appState,
    required this.voicePhotoService,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _listening = false;
  String? _selectedCatId;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _submitQuery() {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return;
    _searchCtrl.clear();
    widget.appState.submitFreeText(q);
    widget.appState.setTab(1);
  }

  Future<void> _toggleVoice() async {
    if (_listening) {
      await widget.voicePhotoService.stopListening();
      setState(() => _listening = false);
      return;
    }
    setState(() => _listening = true);
    final ok = await widget.voicePhotoService.startListening(
      onResult: (words) {
        if (!mounted) return;
        setState(() => _searchCtrl.text = words);
      },
      onUnavailable: (msg) {
        if (!mounted) return;
        setState(() => _listening = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      },
    );
    if (!ok && mounted) setState(() => _listening = false);
  }

  Future<void> _pickQuickPhoto() async {
    final photo = await widget.voicePhotoService.pickPhoto(fromCamera: false);
    if (photo == null || !mounted) return;
    widget.appState.setAttachedPhoto(photo);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Τέλεια! Πήρα τη φωτογραφία σου — θα τη δούμε μαζί.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final issues = _selectedCatId == null
        ? DiagnosisMatcher.searchIssues(_searchCtrl.text)
        : RepairCatalog.categoryById(_selectedCatId!).issues;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 32),
      children: [
        // Hero Describe Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(Icons.build_rounded, color: cs.onPrimaryContainer, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Μην αγχώνεσαι — τι σου έτυχε σήμερα;',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Πες μου με απλά λόγια τι έγινε. Είμαι εδώ να το δούμε μαζί, βήμα-βήμα.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                                fontSize: 13,
                                height: 1.4,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _submitQuery(),
                      minLines: 1,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: 'π.χ. «τρέχει το καζανάκι», «έπεσε το ρελέ» ή «κάνει θόρυβο το πλυντήριο»…',
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: cs.surfaceContainerLow,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: _toggleVoice,
                    tooltip: 'Πες το με τη φωνή σου',
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    icon: Icon(
                      _listening ? Icons.stop_rounded : Icons.mic_rounded,
                      color: _listening ? const Color(0xFFB83227) : cs.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: Tooltip(
                  message: 'Πάμε να το δούμε',
                  child: FilledButton.icon(
                    onPressed: _submitQuery,
                    style: FilledButton.styleFrom(
                      backgroundColor: cs.secondary,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 19),
                    label: const Text('Πάμε να το δούμε'),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _quickChip('💧 Καζανάκι', () => widget.appState.openIssue(RepairCatalog.issueById('cistern'))),
                  _quickChip('⚡ Έπεσε το ρελέ', () => widget.appState.openIssue(RepairCatalog.issueById('breaker_panel'))),
                  _quickChip('🚗 Μπαταρία', () => widget.appState.openIssue(RepairCatalog.issueById('car_battery'))),
                  _quickChip('🛞 Σκασμένο λάστιχο', () => widget.appState.openIssue(RepairCatalog.issueById('car_wheel'))),
                  ActionChip(
                    avatar: const Icon(Icons.photo_camera_outlined, size: 16),
                    label: const Text('Δείξε μου φωτογραφία'),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    onPressed: _pickQuickPhoto,
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Categories Grid Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Πού είναι το πρόβλημα;',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            if (_selectedCatId != null)
              TextButton(
                onPressed: () => setState(() => _selectedCatId = null),
                child: const Text('Όλες'),
              ),
          ],
        ),
        const SizedBox(height: 10),

        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 780
                ? 3
                : (constraints.maxWidth >= 420 ? 2 : 1);
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: RepairCatalog.categories.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 108,
              ),
              itemBuilder: (context, idx) {
                final cat = RepairCatalog.categories[idx];
                final isSelected = _selectedCatId == cat.id;
                return InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() {
                    _selectedCatId = isSelected ? null : cat.id;
                  }),
                  child: Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? cat.accent.withValues(alpha: 0.12)
                          : cs.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isSelected ? cat.accent : cs.outlineVariant,
                        width: isSelected ? 1.8 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: cat.accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(cat.icon, color: cat.accent, size: 20),
                            ),
                            if (cat.safetyLevel == SafetyLevel.high)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFB76E00).withValues(alpha: 0.13),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: const Text(
                                  'Πρώτα η ασφάλεια',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFB76E00),
                                  ),
                                ),
                              )
                            else
                              Text(
                                '${cat.issues.length} συνηθισμένες λύσεις',
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                      color: cs.onSurfaceVariant,
                                    ),
                              ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cat.name,
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            Text(
                              cat.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),

        const SizedBox(height: 20),

        // Issues List
        Text(
          _selectedCatId == null
              ? 'Διάλεξε αυτό που μοιάζει με το δικό σου'
              : 'Λύσεις: ${RepairCatalog.categoryById(_selectedCatId!).name}',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (issues.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Δεν το έχουμε έτοιμο στη λίστα, αλλά μην ανησυχείς! Πάτα παρακάτω για να το δούμε μαζί και να φτιάξουμε ένα απλό σχήμα ειδικά για σένα.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _submitQuery,
                      style: FilledButton.styleFrom(
                        backgroundColor: cs.secondary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(46),
                      ),
                      icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: const Text('Πάμε να το φτιάξουμε μαζί'),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...issues.map((issue) {
            final cat = RepairCatalog.categoryById(issue.categoryId);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: cs.outlineVariant),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                leading: CircleAvatar(
                  backgroundColor: cat.accent.withValues(alpha: 0.14),
                  child: Icon(cat.icon, color: cat.accent, size: 20),
                ),
                title: Text(
                  issue.title,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: Text(
                  issue.summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: Wrap(
                  spacing: 4,
                  children: [
                    IconButton(
                      tooltip: 'Δες το σε 3D',
                      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                      onPressed: () => widget.appState.openIssue(issue, goTo3D: true),
                      icon: const Icon(Icons.view_in_ar_rounded, size: 20),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Βήμα-βήμα ερωτήσεις',
                      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                      onPressed: () => widget.appState.openIssue(issue),
                      icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            );
          }),

        // Private Learning Queue Drafts
        if (widget.appState.learningQueue.isNotEmpty) ...[
          const SizedBox(height: 18),
          Row(
            children: [
              Icon(Icons.lock_outline_rounded, size: 17, color: cs.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Νέα θέματα που προστέθηκαν (Ιδιωτικά)',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...widget.appState.learningQueue.map((item) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: cs.primary.withValues(alpha: 0.28)),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  leading: CircleAvatar(
                    backgroundColor: item.isHighRisk
                        ? const Color(0xFFB83227).withValues(alpha: 0.13)
                        : cs.primaryContainer,
                    child: Icon(
                      item.isHighRisk ? Icons.warning_amber_rounded : Icons.lock_outline_rounded,
                      color: item.isHighRisk ? const Color(0xFFB83227) : cs.primary,
                      size: 19,
                    ),
                  ),
                  title: Text(
                    item.createdTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  subtitle: Text(
                    '«${item.userQuery}» · Ιδιωτικό προσχέδιο',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: cs.primary),
                  onTap: () => widget.appState.openLearningItem(item),
                ),
              )),
        ],

        // Recent Diagnoses
        if (widget.appState.history.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            'Τι είδαμε πρόσφατα',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ...widget.appState.history.take(3).map((rec) => ListTile(
                dense: true,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: cs.outlineVariant),
                ),
                leading: Icon(
                  rec.isSafetyOnly ? Icons.warning_amber_rounded : Icons.check_circle_outline_rounded,
                  color: rec.isSafetyOnly ? const Color(0xFFB76E00) : const Color(0xFF1F7A5A),
                ),
                title: Text('${rec.issueTitle} · ${rec.faultTitle}',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('${rec.categoryName} · ${_humanLikelihood(rec)}'),
                onTap: () => widget.appState.openIssueById(
                  rec.issueId,
                  directFaultId: rec.faultId,
                  goTo3D: true,
                ),
              )),
        ],
      ],
    );
  }

  String _humanLikelihood(DiagnosisRecord rec) {
    if (rec.isSafetyOnly && rec.certainty < 65) return 'Θέλει έλεγχο από ειδικό';
    if (rec.certainty >= 80) return 'Πολύ πιθανό';
    if (rec.certainty >= 60) return 'Αρκετά πιθανό';
    return 'Θέλει έλεγχο από ειδικό';
  }

  Widget _quickChip(String label, VoidCallback onTap) {
    return ActionChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      onPressed: onTap,
    );
  }
}
