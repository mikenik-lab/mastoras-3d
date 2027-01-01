# Μάστορας 3D — Flutter Εφαρμογή (Android, iOS & Web)

Εφαρμογή διάγνωσης και καθοδήγησης για καθημερινές μικροεπισκευές (Υδραυλικά, Ηλεκτρολογικά, Αυτοκίνητο, Οικιακές Συσκευές, Κλιματισμός & Πόρτες/Κλειδαριές).

## Τι περιλαμβάνει
- **Αρχική οθόνη (`HomeScreen`)**: Περιγραφή προβλήματος με κείμενο, φωνή (`speech_to_text`, `el_GR`) ή φωτογραφία (`image_picker`), 6 κατηγορίες και πρόσφατες διαγνώσεις.
- **Έξυπνο Chat (`ChatScreen`)**: Στοχευμένες ερωτήσεις με έτοιμα κουμπιά, αναγνώριση ελεύθερου κειμένου (`DiagnosisMatcher`), κάρτα διάγνωσης και **κίτρινη/κόκκινη κάρτα ασφαλείας** όταν η διάγνωση είναι αβέβαιη ή επικίνδυνη.
- **Διαδραστική οθόνη 3D (`Diagram3DScreen` + `Viewer3DWidget`)**: 7 διαφορετικά 3D σχήματα τομής (`cistern`, `faucet`, `siphon`, `breakerPanel`, `carBattery`, `carWheel`, `appliance`) με περιστροφή, zoom, αναλυτική προβολή (exploded view — κλειδώνει αυτόματα στη λειτουργία ασφαλείας), live animations και checklist βημάτων.
- **Τεχνικοί κοντά σου (`TechniciansScreen` + `PlacesService`)**: Έτοιμη σύνδεση με Google Places API (New) και αυτόματο fallback σε ελληνικά δείγματα δεδομένων ανά ειδικότητα.

## Εκτέλεση
```bash
flutter pub get
flutter run
```

### Live Google Places API (προαιρετικό)
```bash
flutter run --dart-define=GOOGLE_PLACES_API_KEY=ΤΟ_API_KEY_ΣΟΥ
```

### Προσθήκη νέας κατηγορίας ή βλάβης
Όλα τα δέντρα διάγνωσης, τα εξαρτήματα και οι κανόνες ασφαλείας βρίσκονται στο `lib/data/repair_catalog.dart`. Για να προσθέσεις μια νέα βλάβη αρκεί να προσθέσεις ένα νέο `RepairIssue` στην αντίστοιχη κατηγορία.

### Μελλοντική αναβάθμιση σε custom `.glb` / Three.js μοντέλα
Ο `Viewer3DWidget` λειτουργεί offline σε Android, iOS και Web χωρίς εξωτερικά CDNs. Όταν αποκτήσεις επαγγελματικά `.glb` μοντέλα, μπορείς να τα συνδέσεις ανά `SceneType` με `model_viewer_plus` ή `webview_flutter` + Three.js χωρίς να αλλάξεις καθόλου τα υπόλοιπα screens.
