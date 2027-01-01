import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/repair_catalog.dart';
import '../models/repair_models.dart';
import '../services/places_service.dart';
import '../services/voice_photo_service.dart';
import '../state/app_state.dart';

class TechniciansScreen extends StatefulWidget {
  final AppState appState;
  final PlacesService placesService;
  final VoicePhotoService voicePhotoService;

  const TechniciansScreen({
    super.key,
    required this.appState,
    required this.placesService,
    required this.voicePhotoService,
  });

  @override
  State<TechniciansScreen> createState() => _TechniciansScreenState();
}

class _TechniciansScreenState extends State<TechniciansScreen> {
  List<Technician> _results = [];
  bool _loading = true;
  String? _lastProType;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant TechniciansScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_lastProType != widget.appState.selectedProType) {
      _load();
    }
  }

  Future<void> _load() async {
    final target = widget.appState.selectedProType;
    _lastProType = target;
    setState(() => _loading = true);
    final list = await widget.placesService.searchTechnicians(proType: target);
    if (!mounted) return;
    setState(() {
      _results = list;
      _loading = false;
    });
  }

  Future<void> _callNumber(String phone) async {
    final clean = phone.replaceAll(' ', '');
    final uri = Uri(scheme: 'tel', path: clean);
    try {
      final ok = await launchUrl(uri);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Τηλέφωνο: $phone')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Τηλέφωνο: $phone')),
        );
      }
    }
  }

  Future<void> _pickPhoto() async {
    final photo = await widget.voicePhotoService.pickPhoto(fromCamera: false);
    if (photo == null || !mounted) return;
    widget.appState.setAttachedPhoto(photo);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final state = widget.appState;
    final filters = ['Όλοι', ...RepairCatalog.allProTypes];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        // Header + API mode badge
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Τεχνικοί κοντά σου',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    PlacesService.hasLiveApiKey
                        ? 'Live δεδομένα από Google Places API'
                        : 'Δείγμα δεδομένων (έτοιμο για Google Places API key)',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: cs.primary.withValues(alpha: 0.25)),
              ),
              child: Text(
                PlacesService.hasLiveApiKey ? 'Ζωντανά' : 'Δείγμα',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: cs.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Honest demo notice when live API is not configured
        if (!PlacesService.hasLiveApiKey) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFB76E00).withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFB76E00).withValues(alpha: 0.35)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, size: 19, color: Color(0xFFB76E00)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Δοκιμαστική έκδοση: τα ονόματα, τα τηλέφωνα και οι αξιολογήσεις παρακάτω είναι παραδείγματα και δεν στέλνουν αληθινό αίτημα. Οι πραγματικοί τεχνικοί είναι ανεξάρτητοι επαγγελματίες — να ελέγχεις πάντα τη νόμιμη άδειά τους.',
                    style: TextStyle(fontSize: 12.5, height: 1.45, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Attached Diagnosis Summary Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Τι θα στείλεις στον τεχνικό',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 4),
              Text(
                '${state.currentCategory.name} · ${state.currentIssue.title} — ${state.currentFault.title}',
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, height: 1.35),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickPhoto,
                    icon: const Icon(Icons.photo_camera_outlined, size: 18),
                    label: Text(
                      state.attachedPhoto == null ? 'Πρόσθεσε φωτογραφία' : 'Αλλαγή φωτογραφίας',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                  if (state.attachedPhoto != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              state.attachedPhoto!.bytes,
                              width: 38,
                              height: 38,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Φωτογραφία έτοιμη',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                          IconButton(
                            iconSize: 18,
                            onPressed: () => state.setAttachedPhoto(null),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Specialty filter pills
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: filters.map((type) {
              final sel = state.selectedProType == type;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(type, style: const TextStyle(fontSize: 12)),
                  selected: sel,
                  onSelected: (_) {
                    state.setProType(type);
                    _load();
                  },
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 14),

        if (_loading)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_results.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Δεν βρέθηκαν τεχνικοί για την ειδικότητα «${state.selectedProType}».'),
            ),
          )
        else
          ..._results.map((t) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: cs.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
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
                                Text(t.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: cs.primary,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        t.proType,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${t.distanceKm.toStringAsFixed(1)} χλμ · ${t.eta}',
                                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: cs.primaryContainer,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              '★ ${t.rating.toStringAsFixed(1)} (${t.reviews})',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: cs.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(t.specialty, style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant, height: 1.35)),
                      const SizedBox(height: 6),
                      Text(t.priceHint, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () {
                                if (t.isSampleData) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Δοκιμαστική έκδοση: το «${t.name}» είναι παράδειγμα — δεν έγινε αληθινή κλήση.',
                                      ),
                                    ),
                                  );
                                } else {
                                  _callNumber(t.phone);
                                }
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: cs.secondary,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.call_rounded, size: 17),
                              label: Text(
                                t.isSampleData ? 'Κλήση (παράδειγμα)' : 'Κάλεσε τεχνικό',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    t.isSampleData
                                        ? 'Δοκιμαστική προεπισκόπηση — δεν στάλθηκε αληθινό αίτημα στον τεχνικό.'
                                        : 'Αίτημα επικοινωνίας ετοιμάστηκε για «${t.name}».',
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.send_rounded, size: 17),
                            label: Text(t.isSampleData ? 'Δοκιμή' : 'Στείλε', style: const TextStyle(fontSize: 13)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              )),
      ],
    );
  }
}
