import 'dart:async';

import 'package:before_go/models/app_user.dart';
import 'package:before_go/models/checklist.dart';
import 'package:before_go/models/checklist_item.dart';
import 'package:before_go/providers/auth_provider.dart';
import 'package:before_go/providers/checklist_provider.dart';
import 'package:before_go/providers/connectivity_provider.dart';
import 'package:before_go/providers/session_provider.dart';
import 'package:before_go/providers/settings_provider.dart';
import 'package:before_go/providers/weather_provider.dart';
import 'package:before_go/services/checklist_service.dart';
import 'package:before_go/services/draft_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:before_go/services/packing_progress_service.dart';
import 'fake_packing_progress_service.dart';

import 'fake_auth_service.dart';
import 'fake_connectivity_service.dart';
import 'fake_draft_service.dart';
import 'fake_session_service.dart';
import 'fake_settings_service.dart';
import 'fake_weather_cache_service.dart';
import 'fake_weather_service.dart';

/// Checklists kept in memory instead of Firestore, so widget tests can use
/// ChecklistProvider without Firebase. Every write sends the new list to
/// the stream, like Firestore does.
class FakeChecklistService extends ChecklistService {
  FakeChecklistService([List<Checklist> checklists = const []])
      : _checklists = List.of(checklists);

  final List<Checklist> _checklists;
  final _changes = StreamController<List<Checklist>>.broadcast();
  int _nextId = 1;

  /// When set, loading fails with this error.
  Object? loadError;

  /// When true, the first list never arrives (stays in the loading state).
  bool neverLoads = false;

  /// When set, every write fails with this error.
  Object? writeError;

  List<Checklist> get saved => List.unmodifiable(_checklists);

  @override
  Stream<List<Checklist>> watchChecklists(String uid) async* {
    if (neverLoads) {
      yield* StreamController<List<Checklist>>().stream;
      return;
    }
    if (loadError != null) throw loadError!;
    yield List.of(_checklists);
    yield* _changes.stream;
  }

  @override
  Future<String> add(String uid, Checklist checklist) async {
    _throwIfFailing();
    final id = 'new-${_nextId++}';
    _checklists.insert(0, _withId(checklist, id));
    _emit();
    return id;
  }

  @override
  Future<void> update(String uid, Checklist checklist) async {
    _throwIfFailing();
    final index = _checklists.indexWhere((c) => c.id == checklist.id);
    _checklists[index] = checklist;
    _emit();
  }

  @override
  Future<void> delete(String uid, String id) async {
    _throwIfFailing();
    _checklists.removeWhere((c) => c.id == id);
    _emit();
  }

  @override
  Future<void> restore(String uid, Checklist checklist) async {
    _throwIfFailing();
    _checklists.add(checklist);
    _emit();
  }

  void _throwIfFailing() {
    if (writeError != null) throw writeError!;
  }

  void _emit() => _changes.add(List.of(_checklists));

  static Checklist _withId(Checklist c, String id) => Checklist(
        id: id,
        title: c.title,
        city: c.city,
        iconName: c.iconName,
        colorName: c.colorName,
        items: c.items,
        sessionCount: c.sessionCount,
        lastPacked: c.lastPacked,
      );
}

/// The error Firestore gives when there is no connection.
FirebaseException offlineError() =>
    FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');

/// Puts a ChecklistProvider backed by [service] above [child], signed in as
/// a test user. Defaults to [sampleChecklists]. Saved cities come from
/// [settings] (Istanbul, Tekirdağ and Ankara by default) and packing
/// sessions from [sessions] (none by default). The phone is online unless
/// [connectivity] says otherwise.
Widget withChecklists(
  Widget child, {
  FakeChecklistService? service,
  FakeSettingsService? settings,
  FakeWeatherService? weather,
  FakeSessionService? sessions,
  FakeConnectivityService? connectivity,
  FakeDraftService? drafts,
  PackingProgressService? packingProgress,
}) {
  // The real app always has AuthProvider above ChecklistProvider, and the
  // start route (AuthGate) reads it, so tests get a signed-in test user too.
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (_) => AuthProvider(FakeAuthService(
          signedIn: const AppUser(id: 'test-user', email: 'test@example.com'),
        )),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            ChecklistProvider(service ?? FakeChecklistService(sampleChecklists))
              ..setUser('test-user'),
      ),
      ChangeNotifierProvider(
        create: (_) => SessionProvider(sessions ?? FakeSessionService())
          ..setUser('test-user'),
      ),
      ChangeNotifierProvider(
        create: (_) => SettingsProvider(settings ?? FakeSettingsService())
          ..setUser('test-user'),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            ConnectivityProvider(connectivity ?? FakeConnectivityService()),
      ),
      ChangeNotifierProxyProvider<ConnectivityProvider, WeatherProvider>(
        create: (_) => WeatherProvider(
          weather ?? FakeWeatherService(),
          cache: FakeWeatherCacheService(),
        ),
        update: (_, connectivity, provider) =>
            provider!..setOffline(connectivity.isOffline),
      ),
      Provider<DraftService>(create: (_) => drafts ?? FakeDraftService()),
      Provider<PackingProgressService>(
        create: (_) => packingProgress ?? FakePackingProgressService(),
      ),
    ],
    child: child,
  );
}

/// Checklists used by widget tests.
final List<Checklist> sampleChecklists = [
  Checklist(
    id: 'library',
    title: 'Library',
    city: 'Istanbul',
    iconName: 'library',
    sessionCount: 12,
    lastPacked: DateTime(2026, 11, 3),
    items: const [
      ChecklistItem(id: 'l1', name: 'Laptop charger', totalForgets: 3, recentForgets: 2),
      ChecklistItem(id: 'l2', name: 'Headphones', totalForgets: 2),
      ChecklistItem(id: 'l3', name: 'Laptop'),
      ChecklistItem(id: 'l4', name: 'Student ID'),
      ChecklistItem(id: 'l5', name: 'Water bottle'),
    ],
  ),
  Checklist(
    id: 'gym',
    title: 'Gym',
    city: 'Istanbul',
    iconName: 'gym',
    sessionCount: 8,
    lastPacked: DateTime(2026, 11, 10),
    items: const [
      ChecklistItem(id: 'g1', name: 'Towel', totalForgets: 2, recentForgets: 1),
      ChecklistItem(id: 'g2', name: 'Water bottle', totalForgets: 1),
      ChecklistItem(id: 'g3', name: 'Gym shoes'),
    ],
  ),
  Checklist(
    id: 'weekend-trip',
    title: 'Weekend Trip',
    city: 'Tekirdağ',
    iconName: 'trip',
    sessionCount: 3,
    lastPacked: DateTime(2026, 10, 24),
    items: const [
      ChecklistItem(id: 't1', name: 'Phone charger', totalForgets: 2, recentForgets: 2),
      ChecklistItem(id: 't2', name: 'Toothbrush', totalForgets: 1, recentForgets: 1),
      ChecklistItem(id: 't3', name: 'Jacket', totalForgets: 1),
      ChecklistItem(id: 't4', name: 'Wallet'),
    ],
  ),
];
