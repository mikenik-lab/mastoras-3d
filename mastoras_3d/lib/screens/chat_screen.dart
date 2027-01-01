import 'package:material_ui/material_ui.dart';
import '../models/repair_models.dart';
import '../services/voice_photo_service.dart';
import '../state/app_state.dart';

class ChatScreen extends StatefulWidget {
  final AppState appState;
  final VoicePhotoService voicePhotoService;

  const ChatScreen({
    super.key,
    required this.appState,
    required this.voicePhotoService,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  bool _listening = false;

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendText() {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;
    _inputCtrl.clear();
    widget.appState.submitFreeText(text);
    _scrollToBottom();
  }

  Future<void> _toggleMic() async {
    if (_listening) {
      await widget.voicePhotoService.stopListening();
      setState(() => _listening = false);
      return;
    }
    setState(() => _listening = true);
    final ok = await widget.voicePhotoService.startListening(
      onResult: (words) {
        if (!mounted) return;
        setState(() => _inputCtrl.text = words);
      },
      onUnavailable: (msg) {
        if (!mounted) return;
        setState(() => _listening = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      },
    );
    if (!ok && mounted) setState(() => _listening = false);
  }

  Future<void> _attachPhoto() async {
    final photo = await widget.voicePhotoService.pickPhoto(fromCamera: false);
    if (photo == null || !mounted) return;
    widget.appState.setAttachedPhoto(photo);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Πήρα τη φωτογραφία σου! Είναι έτοιμη να τη δούμε μαζί.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final state = widget.appState;
    final issue = state.currentIssue;
    final cat = state.currentCategory;
    final entries = state.chatEntries;

    return Column(
      children: [
        // Context header strip
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest.withValues(alpha: 0.4),
            border: Border(bottom: BorderSide(color: cs.outlineVariant)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: cat.accent.withValues(alpha: 0.16),
                child: Icon(cat.icon, color: cat.accent, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${cat.name} · ${issue.title}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    Text(
                      'Αυτοματοποιημένος βοηθός · δεν αντικαθιστά αδειούχο τεχνικό',
                      style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  state.resetChat();
                  _scrollToBottom();
                },
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Νέα συζήτηση', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ),

        // Attached photo banner
        if (state.attachedPhoto != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: const Color(0xFF1F7A5A).withValues(alpha: 0.10),
            child: Row(
              children: [
                const Icon(Icons.check_circle_rounded, size: 17, color: Color(0xFF1F7A5A)),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Πήρα τη φωτογραφία σου! Είναι έτοιμη να τη δούμε μαζί.',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                  onPressed: () => state.setAttachedPhoto(null),
                  child: const Text('Σβήσιμο', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),

        // Messages List
        Expanded(
          child: ListView.builder(
            controller: _scrollCtrl,
            padding: const EdgeInsets.all(16),
            itemCount: entries.length,
            itemBuilder: (context, idx) {
              final e = entries[idx];
              if (e.faultId != null) {
                final fault = issue.faults[e.faultId!];
                if (fault != null) return _buildDiagnosisCard(context, issue, fault);
              }
              return _buildBubble(context, e, idx == entries.length - 1);
            },
          ),
        ),

        // Input bar
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            decoration: BoxDecoration(
              color: cs.surface,
              border: Border(top: BorderSide(color: cs.outlineVariant)),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: _attachPhoto,
                  tooltip: 'Επισύναψη φωτογραφίας βλάβης',
                  icon: const Icon(Icons.photo_camera_outlined),
                ),
                IconButton(
                  onPressed: _toggleMic,
                  tooltip: 'Φωνητική περιγραφή',
                  icon: Icon(
                    _listening ? Icons.stop_circle_rounded : Icons.mic_none_rounded,
                    color: _listening ? cs.error : null,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _inputCtrl,
                    onSubmitted: (_) => _sendText(),
                    decoration: InputDecoration(
                      hintText: _listening
                          ? 'Σε ακούω… πες μου με την ησυχία σου'
                          : 'Γράψε με δικά σου λόγια τι έγινε…',
                      filled: true,
                      fillColor: cs.surfaceContainerHighest.withValues(alpha: 0.45),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _sendText,
                  tooltip: 'Αποστολή',
                  icon: const Icon(Icons.send_rounded, size: 18),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBubble(BuildContext context, ChatEntry e, bool isLatest) {
    final cs = Theme.of(context).colorScheme;
    final align = e.isUser ? Alignment.centerRight : Alignment.centerLeft;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: e.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (!e.isUser)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 4),
              child: Text(
                'Ο Μάστοράς σου',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ),
          Align(
            alignment: align,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 520),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: e.isUser ? cs.primary : cs.surface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(e.isUser ? 18 : 6),
                  bottomRight: Radius.circular(e.isUser ? 6 : 18),
                ),
                border: e.isUser ? null : Border.all(color: cs.outlineVariant),
              ),
              child: _richSimpleText(
                e.text,
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.45,
                  color: e.isUser ? cs.onPrimary : cs.onSurface,
                ),
              ),
            ),
          ),
          if (!e.isUser && e.options != null && e.options!.isNotEmpty) ...[
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: e.options!.map((opt) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: OutlinedButton(
                      onPressed: isLatest
                          ? () {
                              widget.appState.answerOption(opt);
                              _scrollToBottom();
                            }
                          : null,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: cs.surface,
                        minimumSize: const Size(double.infinity, 48),
                        alignment: Alignment.centerLeft,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                      child: Text(opt.label, style: const TextStyle(fontSize: 13.5, height: 1.3)),
                    ),
                  );
                }).toList(),
              ),
            ),
            if (isLatest) ...[
              const SizedBox(height: 2),
              Text(
                'Ή αν δεν σου ταιριάζει κάτι από αυτά, γράψε μου ελεύθερα από κάτω.',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildDiagnosisCard(BuildContext context, RepairIssue issue, DiagnosisFault fault) {
    final cs = Theme.of(context).colorScheme;
    final alertColor = fault.isHighRisk
        ? const Color(0xFFB83227)
        : (fault.isUncertain ? const Color(0xFFB76E00) : const Color(0xFF1F7A5A));
    final bgTint = alertColor.withValues(alpha: fault.isHighRisk ? 0.12 : (fault.isUncertain ? 0.13 : 0.11));

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      constraints: const BoxConstraints(maxWidth: 560),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: fault.isSafetyOnly ? alertColor.withValues(alpha: 0.7) : cs.outlineVariant,
          width: fault.isSafetyOnly ? 1.6 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: bgTint,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        fault.isHighRisk
                            ? Icons.dangerous_rounded
                            : (fault.isUncertain ? Icons.warning_amber_rounded : Icons.verified_rounded),
                        size: 18,
                        color: alertColor,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          fault.isHighRisk
                              ? 'Περίμενε λίγο — προέχει η ασφάλειά σου'
                              : (fault.isUncertain ? 'Ας το τσεκάρουμε λίγο καλύτερα' : 'Βρήκαμε τι μάλλον φταίει!'),
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: alertColor),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _likelihoodLabel(fault),
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5, color: alertColor),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (issue.isDynamic) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Φτιάχτηκε για σένα',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: cs.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
                if (widget.appState.hasLearningDraftForIssue(issue.id)) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: cs.primary.withValues(alpha: 0.25)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.lock_outline_rounded, size: 15, color: cs.primary),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'Το πρόσθεσα ήδη ως ιδιωτικό προσχέδιο. Η ομάδα μας θα το ελέγξει και θα ζητήσει άδεια από τον διαχειριστή πριν γίνει δημόσιο.',
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 1.35,
                              color: cs.onPrimaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                Text(
                  fault.title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  fault.description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        height: 1.4,
                      ),
                ),

                if (fault.isSafetyOnly) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: bgTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fault.isHighRisk
                              ? 'Καλύτερα μην ανοίξεις ή πειράξεις τίποτα εδώ — δεν αξίζει το ρίσκο. Ένας τεχνικός θα το φτιάξει με ασφάλεια.'
                              : ((fault.difficulty.toLowerCase().contains('ευκολ') ||
                                      fault.difficulty.toLowerCase().contains('εύκολ'))
                                  ? 'Πάμε προσεκτικά! Αν κάπου δυσκολευτείς ή δεις κάτι περίεργο, σταμάτα και ρώτα έναν ειδικό.'
                                  : 'Καλύτερα μην ανοίξεις ή πειράξεις τίποτα εδώ — δεν αξίζει το ρίσκο. Ένας τεχνικός θα το φτιάξει με ασφάλεια.'),
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: alertColor),
                        ),
                        if (fault.possibleCauses.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          const Text('Τι μπορεί να φταίει:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          ...fault.possibleCauses.map((c) => Padding(
                                padding: const EdgeInsets.only(top: 2, left: 6),
                                child: Text('• $c', style: const TextStyle(fontSize: 12)),
                              )),
                        ],
                        const SizedBox(height: 8),
                        const Text(
                          '📷 Αν μπορείς, βγάλε μια φωτογραφία από ασφαλή απόσταση για να την έχει έτοιμη ο τεχνικός.',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                Row(
                  children: [
                    _metaPill(context, 'Πόσο εύκολο', fault.difficulty),
                    const SizedBox(width: 8),
                    _metaPill(context, 'Πόσο θα πάρει', fault.timeEstimate),
                    const SizedBox(width: 8),
                    _metaPill(context, 'Περίπου πόσο', fault.costEstimate),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final tool in fault.tools)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(tool, style: const TextStyle(fontSize: 11.5)),
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                // Two action buttons (technician first when safety-only!)
                if (fault.isSafetyOnly) ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: alertColor),
                      onPressed: () {
                        widget.appState.selectFault(fault.id);
                        widget.appState.setTab(3);
                      },
                      icon: const Icon(Icons.location_on_rounded, size: 18),
                      label: Text('Βρες ${fault.proType} κοντά σου (πιο ασφαλές)'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            widget.appState.selectFault(fault.id);
                            widget.appState.setTab(2);
                          },
                          icon: const Icon(Icons.view_in_ar_rounded, size: 18),
                          label: Text(
                            issue.isDynamic ? 'Δες το σχήμα σου (έλεγχος)' : 'Δες πού είναι (μόνο για έλεγχο)',
                            style: const TextStyle(fontSize: 12),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _attachPhoto,
                        icon: const Icon(Icons.photo_camera_outlined, size: 18),
                        label: const Text('Βγάλε φωτό', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ] else ...[
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            widget.appState.selectFault(fault.id);
                            widget.appState.setTab(2);
                          },
                          icon: const Icon(Icons.view_in_ar_rounded, size: 18),
                          label: Text(
                            issue.isDynamic ? 'Δες το σχήμα που φτιάξαμε' : 'Δείξε μου πού είναι (3D)',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            widget.appState.selectFault(fault.id);
                            widget.appState.setTab(3);
                          },
                          icon: const Icon(Icons.location_on_outlined, size: 18),
                          label: Text('Βρες ${fault.proType}', overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _likelihoodLabel(DiagnosisFault fault) {
    if (fault.isHighRisk) return 'Πρώτα η ασφάλεια';
    if (fault.certainty >= 80) return 'Πολύ πιθανό';
    if (fault.certainty >= 60) return 'Μάλλον αυτό είναι';
    return 'Δεν είμαστε σίγουροι ακόμα';
  }

  Widget _metaPill(BuildContext context, String label, String value) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(label, style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant)),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _richSimpleText(String input, {required TextStyle style}) {
    final parts = input.split('**');
    return RichText(
      text: TextSpan(
        style: style,
        children: [
          for (int i = 0; i < parts.length; i++)
            TextSpan(
              text: parts[i],
              style: i.isOdd ? const TextStyle(fontWeight: FontWeight.w800) : null,
            ),
        ],
      ),
    );
  }
}
