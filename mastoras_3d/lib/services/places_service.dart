import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/repair_models.dart';

class PlacesService {
  // Supply at build time:
  // flutter run --dart-define=GOOGLE_PLACES_API_KEY=YOUR_KEY
  static const String apiKey = String.fromEnvironment('GOOGLE_PLACES_API_KEY');

  static bool get hasLiveApiKey => apiKey.isNotEmpty;

  Future<List<Technician>> searchTechnicians({
    required String proType,
    String city = 'Αθήνα',
  }) async {
    if (hasLiveApiKey) {
      try {
        final uri = Uri.parse('https://places.googleapis.com/v1/places:searchText');
        final res = await http
            .post(
              uri,
              headers: {
                'Content-Type': 'application/json',
                'X-Goog-Api-Key': apiKey,
                'X-Goog-FieldMask':
                    'places.id,places.displayName,places.formattedAddress,places.rating,places.userRatingCount,places.nationalPhoneNumber',
              },
              body: jsonEncode({
                'textQuery': '$proType $city',
                'languageCode': 'el',
                'maxResultCount': 8,
              }),
            )
            .timeout(const Duration(seconds: 8));

        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final places = (data['places'] as List?) ?? [];
          if (places.isNotEmpty) {
            return places.asMap().entries.map((entry) {
              final i = entry.key;
              final p = entry.value as Map<String, dynamic>;
              final displayName = (p['displayName'] as Map<String, dynamic>?)?['text'] as String? ?? 'Τεχνικός';
              return Technician(
                id: p['id'] as String? ?? 'live_$i',
                name: displayName,
                proType: proType,
                specialty: 'Βρέθηκε μέσω Google Places API',
                rating: ((p['rating'] as num?) ?? 4.5).toDouble(),
                reviews: ((p['userRatingCount'] as num?) ?? 0).toInt(),
                distanceKm: 0.6 + i * 0.5,
                eta: 'Επικοινωνήστε για ραντεβού',
                phone: (p['nationalPhoneNumber'] as String?) ?? 'Δεν διατίθεται',
                priceHint: 'Εκτίμηση κατόπιν τηλεφωνικής επικοινωνίας',
                address: (p['formattedAddress'] as String?) ?? city,
                isSampleData: false,
              );
            }).toList();
          }
        }
      } catch (_) {
        // Gracefully fall back to sample data when network/API fails
      }
    }

    return sampleTechnicians.where((t) => proType == 'Όλοι' || t.proType == proType).toList();
  }

  static const List<Technician> sampleTechnicians = [
    // Υδραυλικοί
    Technician(
      id: 'pl1',
      name: 'Νίκος Παπαδόπουλος',
      proType: 'Υδραυλικός',
      specialty: 'Καζανάκια, εντοιχιζόμενα Geberit/Grohe, βρύσες & σιφόνια',
      rating: 4.9,
      reviews: 128,
      distanceKm: 0.8,
      eta: 'Σήμερα σε ~45′',
      phone: '210 000 0142',
      priceHint: 'Επίσκεψη από 25 €',
      address: 'Κέντρο (Δείγμα)',
    ),
    Technician(
      id: 'pl2',
      name: 'Υδραυλικές Λύσεις 24/7',
      proType: 'Υδραυλικός',
      specialty: 'Άμεσες διαρροές, βαλβίδες πλήρωσης & σπιράλ',
      rating: 4.7,
      reviews: 84,
      distanceKm: 1.4,
      eta: 'Διαθέσιμος τώρα',
      phone: '210 000 0298',
      priceHint: 'Επίσκεψη από 30 €',
      address: 'Αμπελόκηποι (Δείγμα)',
    ),
    // Ηλεκτρολόγοι
    Technician(
      id: 'el1',
      name: 'Γιώργος Οικονόμου (Αδειούχος)',
      proType: 'Ηλεκτρολόγος',
      specialty: 'Πίνακες, ρελέ διαρροής, βραχυκυκλώματα & πρίζες',
      rating: 4.9,
      reviews: 162,
      distanceKm: 1.1,
      eta: 'Σήμερα σε ~35′',
      phone: '210 000 0411',
      priceHint: 'Έλεγχος από 30 €',
      address: 'Παγκράτι (Δείγμα)',
    ),
    Technician(
      id: 'el2',
      name: 'ElectroSafe Επείγοντα',
      proType: 'Ηλεκτρολόγος',
      specialty: 'Επείγουσες βλάβες ρεύματος 24/7 & πιστοποιήσεις ΥΔΕ',
      rating: 4.8,
      reviews: 97,
      distanceKm: 2.0,
      eta: 'Διαθέσιμος 24/7',
      phone: '690 000 0772',
      priceHint: 'Επίσκεψη από 35 €',
      address: 'Νέα Σμύρνη (Δείγμα)',
    ),
    // Αυτοκίνητο
    Technician(
      id: 'au1',
      name: 'Express Οδική & Μπαταρίες',
      proType: 'Μηχανικός / Οδική Βοήθεια',
      specialty: 'Εκκίνηση με booster, αντικατάσταση μπαταρίας & λάστιχα επιτόπου',
      rating: 4.8,
      reviews: 214,
      distanceKm: 1.6,
      eta: 'Άφιξη σε ~25′',
      phone: '210 000 0880',
      priceHint: 'Κλήση από 30 €',
      address: 'Κινητή μονάδα (Δείγμα)',
    ),
    Technician(
      id: 'au2',
      name: 'AutoCare Συνεργείο & Βουλκανιζατέρ',
      proType: 'Μηχανικός / Οδική Βοήθεια',
      specialty: 'Διαγνωστικός έλεγχος, μίζα, δυναμό & ελαστικά',
      rating: 4.7,
      reviews: 73,
      distanceKm: 2.4,
      eta: 'Σήμερα έως 20:00',
      phone: '210 000 0554',
      priceHint: 'Έλεγχος από 20 €',
      address: 'Περιστέρι (Δείγμα)',
    ),
    // Συσκευές
    Technician(
      id: 'ap1',
      name: 'Service Συσκευών Κώστας',
      proType: 'Τεχνικός Συσκευών',
      specialty: 'Πλυντήρια ρούχων/πιάτων, ψυγεία & κουζίνες όλων των brands',
      rating: 4.8,
      reviews: 109,
      distanceKm: 1.9,
      eta: 'Αύριο πρωί (09:00)',
      phone: '690 000 0621',
      priceHint: 'Επίσκεψη από 25 €',
      address: 'Χαλάνδρι (Δείγμα)',
    ),
    // Κλιματισμός
    Technician(
      id: 'hv1',
      name: 'Κλίμα & Ψύξη Προτέκ',
      proType: 'Ψυκτικός / Τεχνικός A/C',
      specialty: 'Συντήρηση A/C, συμπλήρωση ψυκτικού & διαρροές',
      rating: 4.9,
      reviews: 91,
      distanceKm: 2.2,
      eta: 'Σήμερα απόγευμα',
      phone: '210 000 0932',
      priceHint: 'Συντήρηση από 35 €',
      address: 'Μαρούσι (Δείγμα)',
    ),
    // Κλειδαράς / Μάστορας
    Technician(
      id: 'gn1',
      name: 'Κλειδαράς & Μικροεπισκευές 24/7',
      proType: 'Κλειδαράς / Μάστορας',
      specialty: 'Πόρτες ασφαλείας, κλειδαριές, μεντεσέδες & έπιπλα',
      rating: 4.8,
      reviews: 145,
      distanceKm: 0.9,
      eta: 'Άφιξη σε ~20′',
      phone: '690 000 0319',
      priceHint: 'Επίσκεψη από 25 €',
      address: 'Κυψέλη (Δείγμα)',
    ),
  ];
}
