import 'package:flutter/foundation.dart';

import 'learning_progress.dart';
import 'topic_detail.dart';

/// Owns the confirmed snapshot for the lifetime of the app.
class ProgressController extends ChangeNotifier {
  ProgressController({
    required Future<ProgressSnapshot> Function() readProgress,
    required Future<void> Function(ProgressSnapshot) writeProgress,
    Future<ConceptInventory> Function()? readInventory,
    DateTime Function()? now,
  }) : _readSavedAssessments = readProgress,
       _persistSnapshot = writeProgress,
       _readInventory = readInventory ?? loadConceptInventory,
       _now = now ?? DateTime.now;

  final Future<ProgressSnapshot> Function() _readSavedAssessments;
  final Future<void> Function(ProgressSnapshot) _persistSnapshot;
  final Future<ConceptInventory> Function() _readInventory;
  final DateTime Function() _now;
  ProgressSnapshot? _snapshot;
  ConceptInventory? _inventory;
  Future<void>? _initialization;
  Future<bool>? _pendingSave;
  bool _disposed = false;
  bool _reading = true;
  bool _inventoryLoading = true;
  bool _saving = false;
  bool _saveFailed = false;

  bool get reading => _reading;
  bool get unavailable => !_reading && _snapshot == null;
  bool get inventoryLoading => _inventoryLoading;
  bool get saving => _saving;
  bool get saveFailed => _saveFailed;
  bool get canAssess => _snapshot != null && !_saving && !_disposed;

  ConceptState? stateFor(ConceptKey key) =>
      _snapshot == null ? null : _snapshot![key]?.state ?? ConceptState.unseen;

  MasterySummary? get overall =>
      _snapshot == null ? null : _inventory?.overall(_snapshot!);

  MasterySummary? forTopic(int id) =>
      _snapshot == null ? null : _inventory?.forTopic(id, _snapshot!);

  MasterySummary? forDetail(TopicDetail detail) => _snapshot == null
      ? null
      : summarizeMastery(conceptKeys(detail), _snapshot!);

  Future<void> initialize() => _initialization ??= Future.wait<void>([
    _loadProgress(),
    _loadInventory(),
  ]);

  Future<void> _loadProgress() async {
    try {
      _snapshot = Map.unmodifiable(await _readSavedAssessments());
    } catch (_) {
      // Missing is handled by the store; a failed read is not zero progress.
      _snapshot = null;
    } finally {
      _reading = false;
      _notify();
    }
  }

  Future<void> _loadInventory() async {
    try {
      _inventory = await _readInventory();
    } catch (_) {
      _inventory = null;
    } finally {
      _inventoryLoading = false;
      _notify();
    }
  }

  /// UI supplies a key from validated detail content. Overlapping requests are
  /// refused while the selector is disabled; only one write can be in flight.
  Future<bool> assess(ConceptKey key, ConceptState state) {
    if (!canAssess || !isValidConceptKey(key)) return Future.value(false);
    if (stateFor(key) == state) return Future.value(true);
    final candidate = Map<ConceptKey, ConceptAssessment>.of(_snapshot!);
    if (state == ConceptState.unseen) {
      candidate.remove(key);
    } else {
      candidate[key] = ConceptAssessment(state, _now().toUtc());
    }
    _saving = true;
    _saveFailed = false;
    // Register the pending write before notifying listeners, including exit.
    final pending = Future<bool>.microtask(
      () => _save(Map.unmodifiable(candidate)),
    );
    _pendingSave = pending;
    _notify();
    return pending;
  }

  Future<bool> _save(ProgressSnapshot candidate) async {
    try {
      await _persistSnapshot(candidate);
      _snapshot = candidate;
      return true;
    } catch (_) {
      _saveFailed = true;
      return false;
    } finally {
      _saving = false;
      _notify();
    }
  }

  Future<void> waitForPendingSave() async {
    await _pendingSave;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
