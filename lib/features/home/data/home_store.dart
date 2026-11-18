import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../onboarding/data/onboarding_repository.dart';

/// What the notification centre lists.
enum NoticeKind {
  reminder('reminder'),
  checkIn('check-in'),
  pauseEnd('pause ends');

  const NoticeKind(this.label);
  final String label;
}

/// One local notification doji set: a 1b check-again reminder, a check-in,
/// or the end of the panic flow's pause.
class Notice {
  const Notice({required this.kind, required this.title, required this.body, required this.at});

  final NoticeKind kind;
  final String title;
  final String body;
  final DateTime at;

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'title': title,
    'body': body,
    'at': at.toUtc().toIso8601String(),
  };

  static Notice? fromJson(Object? j) {
    try {
      final m = j! as Map<String, dynamic>;
      return Notice(
        kind: NoticeKind.values.byName(m['kind'] as String),
        title: m['title'] as String,
        body: m['body'] as String,
        at: DateTime.parse(m['at'] as String),
      );
    } catch (_) {
      return null;
    }
  }
}

/// The notices doji scheduled on this device (`doji.notices.v1`), newest
/// first, 50 kept. A broken record is skipped.
// TODO(backend): server-sent notices join this list once push exists.
class NoticeLog extends Notifier<List<Notice>> {
  static const key = 'doji.notices.v1';
  static const _keep = 50;

  @override
  List<Notice> build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(key);
    if (raw == null) return const [];
    try {
      return [for (final j in jsonDecode(raw) as List) ?Notice.fromJson(j)];
    } catch (_) {
      return const [];
    }
  }

  Future<void> add(Notice n) async {
    state = [n, ...state].take(_keep).toList();
    await ref.read(sharedPreferencesProvider).setString(key, jsonEncode([for (final x in state) x.toJson()]));
  }

  Future<void> clear() async {
    await ref.read(sharedPreferencesProvider).remove(key);
    state = const [];
  }
}

final noticeLogProvider = NotifierProvider<NoticeLog, List<Notice>>(NoticeLog.new);

/// Today's Open and close-your-day reflection (`doji.open.v1`). Only today's
/// record is read back; a new local day starts empty.
class OpenRecord {
  const OpenRecord({
    required this.day,
    this.mood,
    this.openDoneAt,
    this.dayClosed = false,
    this.wentToPlan = '',
    this.doDifferently = '',
    this.mindset,
  });

  /// Local date, yyyy-mm-dd.
  final String day;
  final String? mood;
  final DateTime? openDoneAt;
  final bool dayClosed;
  final String wentToPlan;
  final String doDifferently;
  final int? mindset;

  Map<String, Object?> toJson() => {
    'day': day,
    'mood': mood,
    'openDoneAt': openDoneAt?.toUtc().toIso8601String(),
    'dayClosed': dayClosed,
    'wentToPlan': wentToPlan,
    'doDifferently': doDifferently,
    'mindset': mindset,
  };

  static OpenRecord? fromJson(Map<String, dynamic> m) {
    try {
      final done = m['openDoneAt'] as String?;
      return OpenRecord(
        day: m['day'] as String,
        mood: m['mood'] as String?,
        openDoneAt: done == null ? null : DateTime.parse(done),
        dayClosed: m['dayClosed'] as bool? ?? false,
        wentToPlan: m['wentToPlan'] as String? ?? '',
        doDifferently: m['doDifferently'] as String? ?? '',
        mindset: m['mindset'] as int?,
      );
    } catch (_) {
      return null;
    }
  }
}

String localDay([DateTime? t]) {
  final d = (t ?? clock.now()).toLocal();
  return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

// TODO(backend): sync the open and the reflection with the account.
class OpenRepository {
  OpenRepository(this._ref);

  static const key = 'doji.open.v1';
  final Ref _ref;

  /// Today's record, or null.
  OpenRecord? today() {
    final raw = _ref.read(sharedPreferencesProvider).getString(key);
    if (raw == null) return null;
    try {
      final r = OpenRecord.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      return r?.day == localDay() ? r : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> save(OpenRecord r) =>
      _ref.read(sharedPreferencesProvider).setString(key, jsonEncode(r.toJson()));

  Future<void> clear() => _ref.read(sharedPreferencesProvider).remove(key);
}

final openRepositoryProvider = Provider<OpenRepository>(OpenRepository.new);
