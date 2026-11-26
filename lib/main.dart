import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import 'core/di/injection_container.dart' as di;
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_tokens.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/biometric_provider.dart';
import 'presentation/providers/theme_provider.dart';
import 'presentation/providers/sync_provider.dart';
import 'presentation/screens/auth/login_screen.dart';
import 'presentation/screens/auth/app_lock_screen.dart';
import 'presentation/screens/home/home_screen.dart';

import 'firebase_options.dart';
import 'core/notifications/notification_manager.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'domain/repository/note_repository.dart';
import 'presentation/screens/note_editor/note_editor_screen.dart';
import 'package:home_widget/home_widget.dart';
import 'presentation/providers/notes_provider.dart';
import 'presentation/providers/editor_provider.dart';
import 'presentation/providers/user_profile_provider.dart';
import 'core/security/session_manager.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AppInitializer());
}

class AppInitializer extends StatefulWidget {
  const AppInitializer({super.key});

  @override
  State<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer> {
  bool _initialized = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    try {
      debugPrint('--- APP STARTUP INITIALIZATION START ---');

      // 1. Load dotenv
      debugPrint('   - Loading .env configuration...');
      await dotenv.load(fileName: '.env');
      debugPrint('   - .env configuration loaded successfully.');
      
      // 2. Initialize Firebase
      debugPrint('   - Initializing Firebase...');
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      debugPrint('   - Firebase initialized successfully.');

      // 3. Initialize dependency injection and Isar database
      final workerUrl = dotenv.env['CLOUDFLARE_WORKER_URL'] ?? 'https://your-worker-url.workers.dev';
      final cloudName = dotenv.env['CLOUDINARY_CLOUD_NAME'] ?? 'your_cloudinary_cloud_name';
      
      debugPrint('   - Initializing DI container and Isar...');
      await di.init(
        workerUrl: workerUrl,
        cloudinaryCloudName: cloudName,
      );
      debugPrint('   - DI container and Isar initialized successfully.');

      // 4. Initialize notifications asynchronously in background
      debugPrint('   - Initializing notification system asynchronously...');
      NotificationManager.init().then((_) {
        debugPrint('   - Notification system initialized successfully.');
      }).catchError((e) {
        debugPrint('   - Notification system initialization failed: $e');
      });

      debugPrint('--- APP STARTUP INITIALIZATION COMPLETE ---');

      if (mounted) {
        setState(() {
          _initialized = true;
        });
      }
    } catch (e, stackTrace) {
      debugPrint('Initialization error: $e');
      debugPrint('StackTrace: $stackTrace');
      if (mounted) {
        setState(() {
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_initialized) {
      return const ProviderScope(
        child: MyApp(),
      );
    }

    final isDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final colors = isDark ? NoteSyncColors.dark : NoteSyncColors.light;
    final accent = NoteSyncAccentPreset.amber.resolve(isDark: isDark);
    final onAccent = NoteSyncAccentPreset.amber.resolveOnAccent(isDark: isDark);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: colors.canvas,
        body: Center(
          child: _error != null
              ? Padding(
                  padding: const EdgeInsets.all(NoteSyncSpacing.xxl),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 48,
                        color: colors.danger,
                      ),
                      const SizedBox(height: NoteSyncSpacing.lg),
                      Text(
                        'Failed to initialize app',
                        style: TextStyle(
                          color: colors.inkPrimary,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: NoteSyncSpacing.sm),
                      Text(
                        _error!,
                        style: TextStyle(
                          color: colors.inkSecondary,
                          fontSize: 13.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: NoteSyncSpacing.xxl),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          surfaceTintColor: Colors.transparent,
                          backgroundColor: accent,
                          foregroundColor: onAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(NoteSyncRadii.input),
                          ),
                        ),
                        onPressed: () {
                          setState(() {
                            _error = null;
                          });
                          _initApp();
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/icon/splash_icon.png',
                      width: 140,
                      height: 140,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          Icons.note_alt_outlined,
                          size: 64,
                          color: accent,
                        );
                      },
                    ),
                    const SizedBox(height: NoteSyncSpacing.xxl),
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(accent),
                        strokeWidth: 2.5,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> with WidgetsBindingObserver {
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  StreamSubscription<String?>? _notificationSubscription;
  Timer? _syncTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupBackgroundSyncListeners();
    _setupNotificationClickListener();
    _setupWidgetClickListener();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivitySubscription?.cancel();
    _notificationSubscription?.cancel();
    _syncTimer?.cancel();
    super.dispose();
  }

  void _setupBackgroundSyncListeners() {
    // 1. Connectivity Regained listener
    _connectivitySubscription = di.sl<Connectivity>().onConnectivityChanged.listen((result) {
      if (!result.contains(ConnectivityResult.none)) {
        _triggerBackgroundSync();
      }
    });

    // 2. Periodic Timer (Every 5 minutes)
    _syncTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
      _triggerBackgroundSync();
    });
  }

  void _triggerBackgroundSync() {
    final auth = ref.read(authProvider);
    if (auth is Authenticated) {
      ref.read(syncProvider.notifier).syncNow();
    }
  }

  void _setupNotificationClickListener() {
    _notificationSubscription = NotificationManager.selectNotificationStream.stream.listen(_navigateToNote);

    // Handle launch from terminated state via notification click
    FlutterLocalNotificationsPlugin().getNotificationAppLaunchDetails().then((details) {
      if (details != null && details.didNotificationLaunchApp) {
        final payload = details.notificationResponse?.payload;
        if (payload != null && payload.isNotEmpty) {
          _navigateToNote(payload);
        }
      }
    });
  }

  void _navigateToNote(String? noteId) async {
    if (noteId == null || noteId.isEmpty) return;
    final repo = di.sl<NoteRepository>();
    final result = await repo.getNoteById(noteId);
    result.fold(
      (note) {
        if (note != null) {
          navigatorKey.currentState?.push(
            MaterialPageRoute(builder: (context) => NoteEditorScreen(note: note)),
          );
        }
      },
      (_) {},
    );
  }

  void _setupWidgetClickListener() {
    HomeWidget.initiallyLaunchedFromHomeWidget().then((uri) {
      _handleWidgetClick(uri);
    });

    HomeWidget.widgetClicked.listen((uri) {
      _handleWidgetClick(uri);
    });
  }

  void _handleWidgetClick(Uri? uri) async {
    if (uri != null) {
      if (uri.scheme == 'notesync') {
        if (uri.host == 'quick_capture') {
          navigatorKey.currentState?.push(
            MaterialPageRoute(builder: (context) => const NoteEditorScreen()),
          );
        } else if (uri.host == 'notes') {
          final noteId = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
          if (noteId != null) {
            final repo = di.sl<NoteRepository>();
            final result = await repo.getNoteById(noteId);
            result.fold(
              (note) {
                if (note != null) {
                  navigatorKey.currentState?.push(
                    MaterialPageRoute(builder: (context) => NoteEditorScreen(note: note)),
                  );
                }
              },
              (_) {},
            );
          }
        }
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      final biometric = ref.read(biometricProvider);
      if (biometric.isEnabled) {
        ref.read(biometricProvider.notifier).lock();
      }
    } else if (state == AppLifecycleState.resumed) {
      _triggerBackgroundSync();
      
      final authState = ref.read(authProvider);
      if (authState is Authenticated) {
        SessionManager.updateSession(authState.user.uid);
      }
      
      final biometric = ref.read(biometricProvider);
      if (biometric.isEnabled && biometric.isLocked) {
        ref.read(biometricProvider.notifier).authenticate();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(widgetSyncProvider);
    final themeState = ref.watch(themeProvider);
    final authState = ref.watch(authProvider);
    final biometricState = ref.watch(biometricProvider);

    // Listen for auth changes to invalidate providers and trigger immediate sync on login
    ref.listen<AuthState>(authProvider, (previous, next) {
      final prevUid = previous is Authenticated ? previous.user.uid : null;
      final nextUid = next is Authenticated ? next.user.uid : null;

      if (prevUid != nextUid) {
        // Invalidate all user-scoped providers
        ref.invalidate(userIdProvider);
        ref.invalidate(notesStreamProvider);
        ref.invalidate(trashStreamProvider);
        ref.invalidate(vaultStreamProvider);
        ref.invalidate(userProfileProvider);
        ref.invalidate(syncProvider);
        ref.invalidate(noteEditorProvider);
        ref.invalidate(searchQueryProvider);
        ref.invalidate(selectedTagProvider);
        ref.invalidate(selectedFolderProvider);

        if (next is Authenticated) {
          Future.microtask(() {
            ref.read(syncProvider.notifier).syncNow();
          });
        }
      }
    });

    Widget homeWidget;

    if (authState is Authenticated) {
      if (biometricState.isEnabled && biometricState.isLocked) {
        homeWidget = const AppLockScreen();
      } else {
        homeWidget = const HomeScreen();
      }
    } else {
      homeWidget = const LoginScreen();
    }

    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'NoteSync',
      theme: AppTheme.buildTheme(themeState, isDark: false),
      darkTheme: AppTheme.buildTheme(themeState, isDark: true),
      themeMode: themeState.themeMode,
      home: homeWidget,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        FlutterQuillLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en', 'US'),
      ],
    );
  }
}
