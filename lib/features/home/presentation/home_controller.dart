import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/data/broker_link_repository.dart';
import '../../journal/presentation/journal_controller.dart';
import '../../onboarding/data/onboarding_repository.dart';
import '../../onboarding/domain/profile_doji.dart';
import '../data/home_store.dart';
import '../domain/home_models.dart';

/// Auto-disposed: sign-in, sign-out and delete rewrite the stored profile.
final homeProfileProvider = Provider.autoDispose<ProfileDoji>(
  (ref) => ref.watch(onboardingRepositoryProvider).loadProfile() ?? const ProfileDoji(),
);

/// Before or after a trade (post-trade emotion check).
enum EmotionWhen { before, after }

class HomeState {
  const HomeState({
    this.doneTasks = const {},
    this.mood,
    this.openDoneAt,
    this.dayClosed = false,
    this.lastEmotion,
  });

  final Set<SetupTask> doneTasks;

  /// Mood picked on The Open; saved with today's trades.
  final String? mood;
  final DateTime? openDoneAt;
  final bool dayClosed;

  /// "before · 6/10" after the post-trade sheet, shown on the rail.
  final String? lastEmotion;

  bool get openDone => openDoneAt != null;
  bool get setupComplete => doneTasks.length == SetupTask.values.length;

  HomeState copyWith({
    Set<SetupTask>? doneTasks,
    Object? mood = _keep,
    DateTime? openDoneAt,
    bool? dayClosed,
    String? lastEmotion,
  }) => HomeState(
    doneTasks: doneTasks ?? this.doneTasks,
    mood: identical(mood, _keep) ? this.mood : mood as String?,
    openDoneAt: openDoneAt ?? this.openDoneAt,
    dayClosed: dayClosed ?? this.dayClosed,
    lastEmotion: lastEmotion ?? this.lastEmotion,
  );
}

const Object _keep = Object();

/// The open, its mood and the close-your-day reflection are kept for the
/// local day in `doji.open.v1` ([OpenRepository]); the checklist ticks and the
/// last emotion stay in memory.
class HomeController extends Notifier<HomeState> {
  @override
  HomeState build() {
    final r = ref.read(openRepositoryProvider).today();
    return r == null
        ? const HomeState()
        : HomeState(mood: r.mood, openDoneAt: r.openDoneAt, dayClosed: r.dayClosed);
  }

  OpenRecord get _record => ref.read(openRepositoryProvider).today() ?? OpenRecord(day: localDay());

  Future<void> _save(OpenRecord Function(OpenRecord r) change) =>
      ref.read(openRepositoryProvider).save(change(_record));

  void toggleTask(SetupTask task) {
    final next = {...state.doneTasks};
    if (!next.add(task)) next.remove(task);
    state = state.copyWith(doneTasks: next);
  }

  /// Ticks [task] when the trader did it elsewhere (a first coach reply).
  void completeTask(SetupTask task) {
    if (!state.doneTasks.contains(task)) state = state.copyWith(doneTasks: {...state.doneTasks, task});
  }

  void pickMood(String mood) => state = state.copyWith(mood: mood);

  void startOpen() => state = state.copyWith(mood: null);

  Future<void> completeOpen() {
    state = state.copyWith(openDoneAt: clock.now());
    return _save(
      (r) => OpenRecord(
        day: r.day,
        mood: state.mood,
        openDoneAt: state.openDoneAt,
        dayClosed: r.dayClosed,
        wentToPlan: r.wentToPlan,
        doDifferently: r.doDifferently,
        mindset: r.mindset,
      ),
    );
  }

  Future<void> closeDay({String wentToPlan = '', String doDifferently = '', int mindset = 7}) {
    state = state.copyWith(dayClosed: true);
    return _save(
      (r) => OpenRecord(
        day: r.day,
        mood: r.mood,
        openDoneAt: r.openDoneAt,
        dayClosed: true,
        wentToPlan: wentToPlan.trim(),
        doDifferently: doDifferently.trim(),
        mindset: mindset,
      ),
    );
  }

  /// TODO(next-slice): save against the latest trade in the journal (the review
  /// sheet already stores the emotion before and after for a reviewed trade).
  void logEmotion(EmotionWhen when, int intensity, {String? feeling}) => state = state.copyWith(
    lastEmotion: '${feeling == null ? '' : '$feeling '}${when.name} the trade · $intensity/10',
  );
}

final homeControllerProvider = NotifierProvider<HomeController, HomeState>(HomeController.new);

/// The day as the screens read it: trades taken, loss, tilt and the prop
/// drawdown come from the journal, or from the broker while the active
/// account is linked and its figures are fresh.
final homeSnapshotProvider = Provider.autoDispose<HomeSnapshot>((ref) {
  final profile = ref.watch(homeProfileProvider);
  final trades = ref.watch(activeAccountTradesProvider);
  final broker = ref.watch(brokerReadingProvider).value;
  return HomeSnapshot.fromJournal(profile, trades: trades, now: clock.now().toUtc(), broker: broker);
});

/// True on the day the setup was finished: the checklist day.
bool isDayZero(ProfileDoji p) {
  final done = p.completedAt?.toLocal();
  if (done == null) return false;
  final now = clock.now();
  return done.year == now.year && done.month == now.month && done.day == now.day;
}

bool isEvening() => clock.now().hour >= eveningFromHour;
