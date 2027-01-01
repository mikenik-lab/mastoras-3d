import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'screens/chat_screen.dart';
import 'screens/diagram_3d_screen.dart';
import 'screens/home_screen.dart';
import 'screens/technicians_screen.dart';
import 'services/places_service.dart';
import 'services/voice_photo_service.dart';
import 'state/app_state.dart';

void main() {
  runApp(const Mastoras3DApp());
}

class Mastoras3DApp extends StatefulWidget {
  const Mastoras3DApp({super.key});

  @override
  State<Mastoras3DApp> createState() => _Mastoras3DAppState();
}

class _Mastoras3DAppState extends State<Mastoras3DApp> {
  final AppState _appState = AppState();
  final PlacesService _placesService = PlacesService();
  final VoicePhotoService _voicePhotoService = VoicePhotoService();

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _appState,
      builder: (context, _) {
        return MaterialApp(
          title: 'Help Home',
          debugShowCheckedModeBanner: false,
          themeMode: _appState.themeMode,
          theme: _buildLightTheme(),
          darkTheme: _buildDarkTheme(),
          home: _MainShell(
            appState: _appState,
            placesService: _placesService,
            voicePhotoService: _voicePhotoService,
          ),
        );
      },
    );
  }
}

ThemeData _buildLightTheme() {
  const bg = Color(0xFFF8FAFC);
  const surface = Color(0xFFFFFFFF);
  const border = Color(0xFFE2E8F0);
  const primary = Color(0xFF111111);
  const primaryContainer = Color(0xFFE5E7EB);
  const onPrimaryContainer = Color(0xFF111111);
  const accent = Color(0xFFEA580C);
  const textMain = Color(0xFF0F172A);
  const textSub = Color(0xFF475569);

  const cs = ColorScheme(
    brightness: Brightness.light,
    primary: primary,
    onPrimary: Colors.white,
    primaryContainer: primaryContainer,
    onPrimaryContainer: onPrimaryContainer,
    secondary: accent,
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFFFEDD5),
    onSecondaryContainer: Color(0xFF9A3412),
    tertiary: Color(0xFF27272A),
    onTertiary: Colors.white,
    error: Color(0xFFB83227),
    onError: Colors.white,
    surface: surface,
    onSurface: textMain,
    onSurfaceVariant: textSub,
    surfaceContainerLowest: surface,
    surfaceContainerLow: Color(0xFFF8FAFC),
    surfaceContainer: Color(0xFFF1F5F9),
    surfaceContainerHigh: Color(0xFFE2E8F0),
    surfaceContainerHighest: Color(0xFFCBD5E1),
    outline: Color(0xFFCBD5E1),
    outlineVariant: border,
  );

  return _buildSharedTheme(cs, bg, surface, border);
}

ThemeData _buildDarkTheme() {
  const bg = Color(0xFF0F172A);
  const surface = Color(0xFF1E293B);
  const border = Color(0xFF334155);
  const primary = Color(0xFFF8FAFC);
  const primaryContainer = Color(0xFF27272A);
  const onPrimaryContainer = Color(0xFFF8FAFC);
  const accent = Color(0xFFF97316);
  const textMain = Color(0xFFF8FAFC);
  const textSub = Color(0xFF94A3B8);

  const cs = ColorScheme(
    brightness: Brightness.dark,
    primary: primary,
    onPrimary: Color(0xFF111111),
    primaryContainer: primaryContainer,
    onPrimaryContainer: onPrimaryContainer,
    secondary: accent,
    onSecondary: Color(0xFF0F172A),
    secondaryContainer: Color(0xFF7C2D12),
    onSecondaryContainer: Color(0xFFFFEDD5),
    tertiary: Color(0xFFE2E8F0),
    onTertiary: Color(0xFF0F172A),
    error: Color(0xFFEF4444),
    onError: Color(0xFF2B0D0B),
    surface: surface,
    onSurface: textMain,
    onSurfaceVariant: textSub,
    surfaceContainerLowest: Color(0xFF0B1220),
    surfaceContainerLow: Color(0xFF141E30),
    surfaceContainer: Color(0xFF1E293B),
    surfaceContainerHigh: Color(0xFF273449),
    surfaceContainerHighest: Color(0xFF334155),
    outline: Color(0xFF475569),
    outlineVariant: border,
  );

  return _buildSharedTheme(cs, bg, surface, border);
}

ThemeData _buildSharedTheme(ColorScheme cs, Color bg, Color surface, Color border) {
  final isLight = cs.brightness == Brightness.light;
  return ThemeData(
    useMaterial3: true,
    brightness: cs.brightness,
    colorScheme: cs,
    scaffoldBackgroundColor: bg,
    appBarTheme: AppBarTheme(
      backgroundColor: isLight ? cs.primary : surface,
      foregroundColor: isLight ? Colors.white : cs.onSurface,
      iconTheme: IconThemeData(color: isLight ? Colors.white : cs.onSurface),
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      shape: isLight
          ? null
          : Border(bottom: BorderSide(color: border.withValues(alpha: 0.9))),
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: border),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: surface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      indicatorColor: cs.primaryContainer,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? cs.primary : cs.onSurfaceVariant,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 22,
          color: selected ? cs.primary : cs.onSurfaceVariant,
        );
      }),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: surface,
      indicatorColor: cs.primaryContainer,
      selectedIconTheme: IconThemeData(color: cs.primary),
      unselectedIconTheme: IconThemeData(color: cs.onSurfaceVariant),
      selectedLabelTextStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: cs.primary,
      ),
      unselectedLabelTextStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: cs.onSurfaceVariant,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        side: BorderSide(color: border, width: 1.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: surface,
      selectedColor: cs.primaryContainer,
      side: BorderSide(color: border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      labelStyle: TextStyle(fontSize: 12.5, color: cs.onSurface, fontWeight: FontWeight.w600),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: TextStyle(color: cs.onSurfaceVariant, fontSize: 13.5),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: cs.primary, width: 1.6),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: DividerThemeData(color: border, thickness: 1),
  );
}

class _MainShell extends StatelessWidget {
  final AppState appState;
  final PlacesService placesService;
  final VoicePhotoService voicePhotoService;

  const _MainShell({
    required this.appState,
    required this.placesService,
    required this.voicePhotoService,
  });

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 840;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final pages = [
      HomeScreen(appState: appState, voicePhotoService: voicePhotoService),
      ChatScreen(appState: appState, voicePhotoService: voicePhotoService),
      Diagram3DScreen(appState: appState),
      TechniciansScreen(
        appState: appState,
        placesService: placesService,
        voicePhotoService: voicePhotoService,
      ),
    ];

    const destinations = [
      NavigationDestination(
        icon: Icon(Icons.home_outlined),
        selectedIcon: Icon(Icons.home_rounded),
        label: 'Αρχική',
      ),
      NavigationDestination(
        icon: Icon(Icons.chat_bubble_outline_rounded),
        selectedIcon: Icon(Icons.chat_bubble_rounded),
        label: 'Chat',
      ),
      NavigationDestination(
        icon: Icon(Icons.view_in_ar_outlined),
        selectedIcon: Icon(Icons.view_in_ar_rounded),
        label: '3D Οδηγός',
      ),
      NavigationDestination(
        icon: Icon(Icons.location_on_outlined),
        selectedIcon: Icon(Icons.location_on_rounded),
        label: 'Τεχνικοί',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Image.asset(
                'assets/images/help_home_logo.png',
                height: 28,
                fit: BoxFit.contain,
                semanticLabel: 'Help Home logo',
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Help Home',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Πληροφορίες & αρχείο ερωτήσεων',
            icon: const Icon(Icons.shield_outlined),
            onSelected: (value) {
              if (value == 'terms') {
                _showTermsDialog(context);
              } else if (value == 'log') {
                _showQuestionLogDialog(context, appState);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'terms',
                child: Row(
                  children: [
                    Icon(Icons.privacy_tip_outlined, size: 18),
                    SizedBox(width: 10),
                    Text('Όροι & Απόρρητο'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'log',
                child: Row(
                  children: [
                    const Icon(Icons.description_outlined, size: 18),
                    const SizedBox(width: 10),
                    Text('Αρχείο ερωτήσεων (${appState.questionLog.length})'),
                  ],
                ),
              ),
            ],
          ),
          IconButton(
            tooltip: isDark ? 'Φωτεινό θέμα' : 'Σκοτεινό θέμα',
            onPressed: appState.toggleTheme,
            icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: !appState.acceptedTerms
          ? _FirstTimeTermsView(onAccept: appState.acceptTerms)
          : isWide
              ? Row(
                  children: [
                    NavigationRail(
                      selectedIndex: appState.tabIndex,
                      onDestinationSelected: appState.setTab,
                      labelType: NavigationRailLabelType.all,
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.home_outlined),
                          selectedIcon: Icon(Icons.home_rounded),
                          label: Text('Αρχική'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.chat_bubble_outline_rounded),
                          selectedIcon: Icon(Icons.chat_bubble_rounded),
                          label: Text('Chat'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.view_in_ar_outlined),
                          selectedIcon: Icon(Icons.view_in_ar_rounded),
                          label: Text('3D Οδηγός'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.location_on_outlined),
                          selectedIcon: Icon(Icons.location_on_rounded),
                          label: Text('Τεχνικοί'),
                        ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(
                      child: IndexedStack(
                        index: appState.tabIndex,
                        children: pages,
                      ),
                    ),
                  ],
                )
              : IndexedStack(
                  index: appState.tabIndex,
                  children: pages,
                ),
      bottomNavigationBar: (!appState.acceptedTerms || isWide)
          ? null
          : NavigationBar(
              selectedIndex: appState.tabIndex,
              onDestinationSelected: appState.setTab,
              destinations: destinations,
            ),
    );
  }
}

void _showTermsDialog(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Όροι χρήσης & Απόρρητο', style: TextStyle(fontWeight: FontWeight.w800)),
      content: const SingleChildScrollView(
        child: _TermsBulletContent(),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Κλείσιμο'),
        ),
      ],
    ),
  );
}

void _showQuestionLogDialog(BuildContext context, AppState appState) {
  final items = appState.questionLog;
  final cs = Theme.of(context).colorScheme;
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Αρχείο ερωτήσεων (${items.length})', style: const TextStyle(fontWeight: FontWeight.w800)),
      content: SizedBox(
        width: 440,
        child: items.isEmpty
            ? const Text(
                'Δεν έχει καταγραφεί ακόμα καμία ερώτηση σε αυτή τη συνεδρία. Ό,τι ρωτάνε οι χρήστες αποθηκεύεται εδώ σε έτοιμη μορφή αρχείου.',
                style: TextStyle(fontSize: 13.5, height: 1.5),
              )
            : ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 300),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: items.length,
                  separatorBuilder: (_, _) => Divider(color: cs.outlineVariant, height: 14),
                  itemBuilder: (_, i) {
                    final q = items[i];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(q.text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        const SizedBox(height: 2),
                        Text(
                          '${q.wasUnknown ? "Νέο θέμα (ιδιωτικό)" : "Υπάρχων οδηγός"} · ${q.issueTitle}${q.isHighRisk ? " · Υψηλός κίνδυνος" : ""}',
                          style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                        ),
                      ],
                    );
                  },
                ),
              ),
      ),
      actions: [
        if (items.isNotEmpty)
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: appState.exportQuestionsJson()));
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Το αρχείο ερωτήσεων αντιγράφηκε! Στείλε το εδώ για ανάλυση.'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.copy_rounded, size: 17),
            label: const Text('Αντιγραφή αρχείου'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Κλείσιμο'),
        ),
      ],
    ),
  );
}

class _FirstTimeTermsView extends StatelessWidget {
  final VoidCallback onAccept;
  const _FirstTimeTermsView({required this.onAccept});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Πριν ξεκινήσουμε',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Μερικά απλά πράγματα για να είσαι πάντα ασφαλής:',
                style: TextStyle(fontSize: 13.5, color: cs.onSurfaceVariant, height: 1.45),
              ),
              const SizedBox(height: 16),
              const _TermsBulletContent(),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: cs.secondary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(50),
                  ),
                  onPressed: onAccept,
                  child: const Text(
                    'Κατάλαβα και συμφωνώ',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TermsBulletContent extends StatelessWidget {
  const _TermsBulletContent();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final items = [
      ('Μόνο για ενημέρωση', 'Οι οδηγίες και τα 3D σχήματα είναι ενδεικτικά. Το Help Home είναι αυτοματοποιημένος βοηθός και δεν αντικαθιστά αδειούχο τεχνικό.'),
      ('Επικίνδυνες καταστάσεις', 'Σε διαρροή αερίου, καπνό, φωτιά, σπινθήρες ή κίνδυνο στον δρόμο απομακρύνσου και κάλεσε αμέσως 112 / 199 / 166.'),
      ('Εγγύηση & ηλικία 18+', 'Η χρήση απευθύνεται σε ενήλικες. Αν ανοίξεις μόνος σου καινούργια συσκευή ή αυτοκίνητο, μπορεί να χαθεί η εγγύηση.'),
      ('Φωτογραφίες, φωνή & ερωτήσεις', 'Μην γράφεις ονόματα, τηλέφωνα, πρόσωπα ή προσωπικά έγγραφα. Το κείμενο των ερωτήσεων στέλνεται ανώνυμα για βελτίωση της εφαρμογής.'),
      ('Δοκιμαστική έκδοση', 'Τα ονόματα τεχνικών αυτή τη στιγμή είναι παραδείγματα. Αυτό το κείμενο είναι προσχέδιο υπό έλεγχο από δικηγόρο.'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: items
          .map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Icon(Icons.check_circle_outline_rounded, size: 17, color: cs.primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(fontSize: 13.5, color: cs.onSurface, height: 1.48),
                        children: [
                          TextSpan(text: '${e.$1}: ', style: const TextStyle(fontWeight: FontWeight.w800)),
                          TextSpan(text: e.$2, style: TextStyle(color: cs.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}
