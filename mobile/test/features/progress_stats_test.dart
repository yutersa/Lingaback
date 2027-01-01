import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lingua_math_core/lingua_math_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yazykoved_mobile/core/database/app_database.dart';
import 'package:yazykoved_mobile/core/error/app_failure.dart';
import 'package:yazykoved_mobile/core/error/result.dart';
import 'package:yazykoved_mobile/core/haptics/app_haptics.dart';
import 'package:yazykoved_mobile/core/theme/app_theme.dart';
import 'package:yazykoved_mobile/features/profile/data/progress_stats_repository_impl.dart';
import 'package:yazykoved_mobile/features/profile/domain/progress_stats_models.dart';
import 'package:yazykoved_mobile/features/profile/domain/progress_stats_repository.dart';
import 'package:yazykoved_mobile/features/profile/presentation/progress_stats_cubit.dart';
import 'package:yazykoved_mobile/features/profile/presentation/progress_stats_page.dart';
import 'package:yazykoved_mobile/features/profile/presentation/progress_stats_state.dart';
import 'package:yazykoved_mobile/l10n/generated/app_localizations.dart';

import '../database/sqlite_test_bootstrap.dart';

final class _FakeProgressStatsRepository({
  required final Map<ProgressPeriod, Result<ProgressStatsSnapshot, AppFailure>>
  responses,
}) implements ProgressStatsRepository {
  final List<ProgressPeriod> requestedPeriods = <ProgressPeriod>[];

  @override
  Future<Result<ProgressStatsSnapshot, AppFailure>> loadStats({
    ProgressPeriod period = ProgressPeriod.days90,
  }) async {
    requestedPeriods.add(period);
    return responses[period] ?? Err(AppFailure.unexpected());
  }
}

ProgressStatsSnapshot _sampleSnapshot({
  required ProgressPeriod period,
  required int activeDaysCount,
  bool hasAnyActivity = true,
}) {
  final baseDay = DateTime(2026, 4, 10);
  final totalCells = period == ProgressPeriod.days30 ? 30 : 91;
  final startDay = DateTime(
    baseDay.year,
    baseDay.month,
    baseDay.day - (totalCells - 1),
  );
  final cells = List<ActivityDayCell>.generate(totalCells, (index) {
    final day = DateTime(startDay.year, startDay.month, startDay.day + index);
    final active = hasAnyActivity && index >= totalCells - activeDaysCount;
    return ActivityDayCell(
      dateLocal: day,
      activityPoints: active ? 40 : 0,
      intensityLevel: active ? 3 : 0,
    );
  });

  return ProgressStatsSnapshot(
    currentLevel: CefrLevel.b1,
    totalXp: hasAnyActivity ? 1450 : 0,
    dailyXpEarned: hasAnyActivity ? 40 : 0,
    dailyGoalXp: 50,
    currentStreak: hasAnyActivity ? 4 : 0,
    longestStreak: hasAnyActivity ? 9 : 0,
    period: period,
    heatmapDays: cells,
    activeDaysCount: hasAnyActivity ? activeDaysCount : 0,
    vocab: hasAnyActivity
        ? const VocabMasteryBreakdown(
            totalCount: 12,
            masteredCount: 5,
            learningCount: 4,
            newCount: 3,
            dueNowCount: 2,
          )
        : const VocabMasteryBreakdown(
            totalCount: 0,
            masteredCount: 0,
            learningCount: 0,
            newCount: 0,
            dueNowCount: 0,
          ),
    skills: hasAnyActivity
        ? const [
            SkillProgressItem(
              kind: SkillKind.grammar,
              scoreRatio: 0.75,
              samplesCount: 4,
            ),
            SkillProgressItem(
              kind: SkillKind.vocab,
              scoreRatio: 0.52,
              samplesCount: 12,
            ),
            SkillProgressItem(
              kind: SkillKind.reading,
              scoreRatio: 0.85,
              samplesCount: 2,
            ),
            SkillProgressItem(
              kind: SkillKind.listening,
              scoreRatio: 0.8,
              samplesCount: 3,
            ),
            SkillProgressItem(
              kind: SkillKind.speaking,
              scoreRatio: 0.6,
              samplesCount: 2,
            ),
          ]
        : const [
            SkillProgressItem(
              kind: SkillKind.grammar,
              scoreRatio: 0,
              samplesCount: 0,
            ),
            SkillProgressItem(
              kind: SkillKind.vocab,
              scoreRatio: 0,
              samplesCount: 0,
            ),
            SkillProgressItem(
              kind: SkillKind.reading,
              scoreRatio: 0,
              samplesCount: 0,
            ),
            SkillProgressItem(
              kind: SkillKind.listening,
              scoreRatio: 0,
              samplesCount: 0,
            ),
            SkillProgressItem(
              kind: SkillKind.speaking,
              scoreRatio: 0,
              samplesCount: 0,
            ),
          ],
    hasAnyActivity: hasAnyActivity,
  );
}

Future<void> _seedRichDatabase(AppDatabase db, DateTime nowLocal) async {
  int msDaysAgo(int daysAgo, {int hour = 12}) => DateTime(
    nowLocal.year,
    nowLocal.month,
    nowLocal.day - daysAgo,
    hour,
  ).toUtc().millisecondsSinceEpoch;

  final nowMs = nowLocal.toUtc().millisecondsSinceEpoch;

  await db.customStatement(
    '''
    INSERT INTO local_user_profile (
      user_id, email, display_name, current_level, elo_rating,
      last_heart_regen_at_ms, total_xp, daily_xp_earned, daily_goal_xp,
      current_streak, longest_streak, last_activity_date, updated_at_ms
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);
    ''',
    [
      'user-1',
      'learner@example.com',
      'Иван',
      'B1',
      1420,
      nowMs,
      1450,
      40,
      50,
      4,
      9,
      '2026-04-10',
      nowMs,
    ],
  );

  await db.customStatement(
    '''
    INSERT INTO cached_exercises (
      id, exercise_type, topic, question, difficulty_elo, cefr_level, updated_at_ms
    ) VALUES
      ('ex-listen', 'listening', 'travel', 'Listen carefully', 1300, 'B1', ?),
      ('ex-speak', 'speaking', 'travel', 'Speak aloud', 1300, 'B1', ?),
      ('ex-mc', 'multiple_choice', 'grammar', 'Pick one', 1200, 'B1', ?);
    ''',
    [nowMs, nowMs, nowMs],
  );

  await db.customStatement(
    '''
    INSERT INTO local_lesson_sessions (
      id, user_id, state, accuracy_ratio, xp_earned, correct_count,
      started_at_ms, completed_at_ms
    ) VALUES
      ('ls-today', 'user-1', 'completed', 0.9, 45, 7, ?, ?),
      ('ls-10d', 'user-1', 'completed', 0.7, 80, 6, ?, ?),
      ('ls-60d', 'user-1', 'completed', 0.5, 30, 5, ?, ?),
      ('ls-120d', 'user-1', 'completed', 1.0, 25, 7, ?, ?),
      ('ls-empty', 'user-1', 'loading', 0.0, 0, 0, ?, NULL);
    ''',
    [
      msDaysAgo(0),
      msDaysAgo(0),
      msDaysAgo(10),
      msDaysAgo(10),
      msDaysAgo(60),
      msDaysAgo(60),
      msDaysAgo(120),
      msDaysAgo(120),
      msDaysAgo(15),
    ],
  );

  await db.customStatement('''
    INSERT INTO local_lesson_session_items (
      lesson_id, slot_index, exercise_id, exercise_type, topic, question,
      difficulty_elo, cefr_level
    ) VALUES
      ('ls-today', 0, 'ex-listen', 'listening', 'travel', 'Listen', 1300, 'B1'),
      ('ls-today', 1, 'ex-listen', 'listening', 'travel', 'Listen 2', 1300, 'B1'),
      ('ls-today', 2, 'ex-speak', 'speaking', 'travel', 'Speak', 1300, 'B1'),
      ('ls-10d', 0, 'ex-listen', 'listening', 'travel', 'Listen', 1300, 'B1'),
      ('ls-60d', 0, 'ex-speak', 'speaking', 'travel', 'Speak', 1300, 'B1'),
      ('ls-120d', 0, 'ex-listen', 'listening', 'travel', 'Listen', 1300, 'B1');
  ''');

  await db.customStatement(
    '''
    INSERT INTO cached_reading_passages (
      id, source_test_id, passage_number, title, body_text, word_count,
      estimated_minutes, primary_interest, cefr_level, difficulty_elo,
      updated_at_ms, local_status, local_last_accuracy_ratio, local_completed_at_ms
    ) VALUES
      ('rp-5d', 't1', 1, 'Solar Power', 'Body', 350, 4, 'tech', 'B1', 1300, ?, 'completed', 0.8, ?),
      ('rp-45d', 't2', 2, 'Deep Sea', 'Body', 420, 5, 'science', 'B1', 1350, ?, 'completed', 1.0, ?),
      ('rp-draft', 't3', 3, 'Draft', 'Body', 300, 3, 'art', 'A2', 1100, ?, 'in_progress', 0.2, NULL);
    ''',
    [nowMs, msDaysAgo(5), nowMs, msDaysAgo(45), nowMs],
  );

  await db.customStatement(
    '''
    INSERT INTO local_vocab_items (
      id, user_id, word, translation, interval_days, repetition,
      last_reviewed_at_ms, next_review_at_ms, updated_at_ms
    ) VALUES
      ('v1', 'user-1', 'resilient', 'устойчивый', 21, 4, ?, ?, ?),
      ('v2', 'user-1', 'vivid', 'яркий', 14, 3, ?, ?, ?),
      ('v3', 'user-1', 'brief', 'краткий', 7, 3, ?, ?, ?),
      ('v4', 'user-1', 'steady', 'ровный', 3, 1, NULL, ?, ?),
      ('v5', 'user-1', 'crisp', 'чёткий', 0, 0, NULL, ?, ?);
    ''',
    [
      msDaysAgo(20),
      msDaysAgo(-10),
      nowMs,
      msDaysAgo(20),
      msDaysAgo(1),
      nowMs,
      msDaysAgo(0),
      msDaysAgo(0),
      nowMs,
      msDaysAgo(-5),
      nowMs,
      msDaysAgo(2),
      nowMs,
    ],
  );

  await db.customStatement(
    '''
    INSERT INTO cached_knowledge_nodes (id, code, title, cefr_level, updated_at_ms)
    VALUES
      ('kn-1', 'present_perfect', 'Present Perfect', 'B1', ?),
      ('kn-2', 'conditionals', 'Conditionals', 'B1', ?);
    ''',
    [nowMs, nowMs],
  );

  await db.customStatement(
    '''
    INSERT INTO local_knowledge_mastery (user_id, node_id, mastery, updated_at_ms)
    VALUES
      ('user-1', 'kn-1', 0.6, ?),
      ('user-1', 'kn-2', 0.9, ?);
    ''',
    [nowMs, nowMs],
  );
}

Widget _wrapPage(ProgressStatsCubit cubit) => MaterialApp(
  theme: AppTheme.dark,
  locale: const Locale('ru'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: BlocProvider<ProgressStatsCubit>.value(
    value: cubit,
    child: const ProgressStatsPage(),
  ),
);

void main() {
  setUpAll(() async {
    await ensureSqliteLoadedForTests();
  });

  group('ProgressStatsRepositoryImpl (in-memory Drift SQLite)', () {
    late AppDatabase db;
    late ProgressStatsRepositoryImpl repository;
    final fixedNow = DateTime(2026, 4, 10, 15, 30);

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repository = ProgressStatsRepositoryImpl(db, nowProvider: () => fixedNow);
    });

    tearDown(() async {
      await db.close();
    });

    test('returns safe zeroed snapshot when database is empty', () async {
      final result90 = await repository.loadStats();
      expect(result90.isOk, isTrue);
      final snap90 = result90.valueOrNull;
      expect(snap90, isNotNull);
      if (snap90 == null) {
        return;
      }

      expect(snap90.currentLevel, CefrLevel.a1);
      expect(snap90.totalXp, 0);
      expect(snap90.activeDaysCount, 0);
      expect(snap90.heatmapDays.length, 91);
      expect(snap90.hasAnyActivity, isFalse);
      expect(snap90.vocab.totalCount, 0);
      expect(snap90.skills.length, 5);
      for (final skill in snap90.skills) {
        expect(skill.scoreRatio, 0.0);
        expect(skill.samplesCount, 0);
      }

      final result30 = await repository.loadStats(
        period: ProgressPeriod.days30,
      );
      expect(result30.valueOrNull?.heatmapDays.length, 30);
    });

    test('aggregates lessons, reading, vocab, mastery, streak backfill, and periods', () async {
      await _seedRichDatabase(db, fixedNow);

      final res90 = await repository.loadStats();
      final snap90 = res90.valueOrNull;
      expect(snap90, isNotNull);
      if (snap90 == null) {
        return;
      }

      expect(snap90.currentLevel, CefrLevel.b1);
      expect(snap90.totalXp, 1450);
      expect(snap90.dailyXpEarned, 40);
      expect(snap90.dailyGoalXp, 50);
      expect(snap90.currentStreak, 4);
      expect(snap90.longestStreak, 9);
      expect(snap90.hasAnyActivity, isTrue);
      expect(snap90.heatmapDays.length, 91);

      expect(snap90.vocab.totalCount, 5);
      expect(snap90.vocab.masteredCount, 2);
      expect(snap90.vocab.learningCount, 2);
      expect(snap90.vocab.newCount, 1);
      expect(snap90.vocab.dueNowCount, 3);

      final lastFourCells = snap90.heatmapDays.sublist(
        snap90.heatmapDays.length - 4,
      );
      for (final cell in lastFourCells) {
        expect(cell.intensityLevel, greaterThanOrEqualTo(1));
      }

      final cell10dAgo = snap90.heatmapDays[snap90.heatmapDays.length - 11];
      expect(cell10dAgo.activityPoints, 80);
      expect(cell10dAgo.intensityLevel, 4);

      final cell15dAgo = snap90.heatmapDays[snap90.heatmapDays.length - 16];
      expect(cell15dAgo.activityPoints, 0);
      expect(cell15dAgo.intensityLevel, 0);

      final skillMap90 = {for (final s in snap90.skills) s.kind: s};
      expect(skillMap90[SkillKind.grammar]?.scoreRatio, closeTo(0.75, 0.001));
      expect(skillMap90[SkillKind.grammar]?.samplesCount, 2);
      expect(skillMap90[SkillKind.vocab]?.samplesCount, 5);
      expect(skillMap90[SkillKind.vocab]?.scoreRatio, greaterThan(0.2));
      expect(skillMap90[SkillKind.vocab]?.scoreRatio, lessThan(0.8));
      expect(skillMap90[SkillKind.reading]?.scoreRatio, closeTo(0.9, 0.001));
      expect(skillMap90[SkillKind.reading]?.samplesCount, 2);
      expect(skillMap90[SkillKind.listening]?.scoreRatio, closeTo(0.8, 0.001));
      expect(skillMap90[SkillKind.listening]?.samplesCount, 2);
      expect(skillMap90[SkillKind.speaking]?.scoreRatio, closeTo(0.7, 0.001));
      expect(skillMap90[SkillKind.speaking]?.samplesCount, 2);

      final res30 = await repository.loadStats(period: ProgressPeriod.days30);
      final snap30 = res30.valueOrNull;
      expect(snap30, isNotNull);
      if (snap30 == null) {
        return;
      }

      expect(snap30.heatmapDays.length, 30);
      expect(snap30.activeDaysCount, 7);
      final skillMap30 = {for (final s in snap30.skills) s.kind: s};
      expect(skillMap30[SkillKind.reading]?.scoreRatio, closeTo(0.8, 0.001));
      expect(skillMap30[SkillKind.reading]?.samplesCount, 1);
      expect(skillMap30[SkillKind.speaking]?.scoreRatio, closeTo(0.9, 0.001));
      expect(skillMap30[SkillKind.speaking]?.samplesCount, 1);

      final resAll = await repository.loadStats(period: ProgressPeriod.allTime);
      final snapAll = resAll.valueOrNull;
      expect(snapAll, isNotNull);
      if (snapAll == null) {
        return;
      }

      expect(snapAll.heatmapDays.length, 91);
      expect(snapAll.activeDaysCount, greaterThan(snap90.activeDaysCount));
      final skillMapAll = {for (final s in snapAll.skills) s.kind: s};
      expect(skillMapAll[SkillKind.listening]?.samplesCount, 3);
      expect(
        skillMapAll[SkillKind.listening]?.scoreRatio,
        closeTo((0.9 + 0.7 + 1.0) / 3, 0.001),
      );
    });
  });

  group('ProgressStatsCubit', () {
    test('loads default period and switches periods cleanly', () async {
      final repo = _FakeProgressStatsRepository(
        responses: {
          ProgressPeriod.days30: Ok(
            _sampleSnapshot(period: ProgressPeriod.days30, activeDaysCount: 8),
          ),
          ProgressPeriod.days90: Ok(
            _sampleSnapshot(period: ProgressPeriod.days90, activeDaysCount: 22),
          ),
          ProgressPeriod.allTime: Ok(
            _sampleSnapshot(
              period: ProgressPeriod.allTime,
              activeDaysCount: 41,
            ),
          ),
        },
      );
      final cubit = ProgressStatsCubit(repo);
      addTearDown(cubit.close);

      expect(cubit.state, isA<ProgressStatsLoading>());
      await cubit.load();
      expect(cubit.state, isA<ProgressStatsLoaded>());
      expect((cubit.state as ProgressStatsLoaded).snapshot.activeDaysCount, 22);

      await cubit.selectPeriod(ProgressPeriod.days30);
      expect(
        (cubit.state as ProgressStatsLoaded).snapshot.period,
        ProgressPeriod.days30,
      );
      expect((cubit.state as ProgressStatsLoaded).snapshot.activeDaysCount, 8);

      await cubit.selectPeriod(ProgressPeriod.allTime);
      expect(
        (cubit.state as ProgressStatsLoaded).snapshot.period,
        ProgressPeriod.allTime,
      );
      expect((cubit.state as ProgressStatsLoaded).snapshot.activeDaysCount, 41);
      expect(repo.requestedPeriods, [
        ProgressPeriod.days90,
        ProgressPeriod.days30,
        ProgressPeriod.allTime,
      ]);
    });

    test('emits ProgressStatsError on failure and recovers on retry', () async {
      final responses =
          <ProgressPeriod, Result<ProgressStatsSnapshot, AppFailure>>{
            ProgressPeriod.days90: Err(
              AppFailure.unexpected(uiMessageRu: 'Ошибка загрузки статистики'),
            ),
          };
      final repo = _FakeProgressStatsRepository(responses: responses);
      final cubit = ProgressStatsCubit(repo);
      addTearDown(cubit.close);

      await cubit.load();
      expect(cubit.state, isA<ProgressStatsError>());

      responses[ProgressPeriod.days90] = Ok(
        _sampleSnapshot(period: ProgressPeriod.days90, activeDaysCount: 14),
      );
      await cubit.load();
      expect(cubit.state, isA<ProgressStatsLoaded>());
      expect((cubit.state as ProgressStatsLoaded).snapshot.activeDaysCount, 14);
    });
  });

  group('ProgressStatsPage widget tests', () {
    setUp(() {
      AppHaptics.configureForTest(enabled: false);
    });

    testWidgets(
      'renders hero KPIs, heatmap, vocab breakdown, radar and switches periods',
      (tester) async {
        final repo = _FakeProgressStatsRepository(
          responses: {
            ProgressPeriod.days30: Ok(
              _sampleSnapshot(
                period: ProgressPeriod.days30,
                activeDaysCount: 7,
              ),
            ),
            ProgressPeriod.days90: Ok(
              _sampleSnapshot(
                period: ProgressPeriod.days90,
                activeDaysCount: 19,
              ),
            ),
            ProgressPeriod.allTime: Ok(
              _sampleSnapshot(
                period: ProgressPeriod.allTime,
                activeDaysCount: 38,
              ),
            ),
          },
        );
        final cubit = ProgressStatsCubit(repo);
        addTearDown(cubit.close);
        unawaited(cubit.load());

        await tester.pumpWidget(_wrapPage(cubit));
        await tester.pumpAndSettle();

        expect(find.text('Мой прогресс'), findsOneWidget);
        expect(find.text('B1'), findsOneWidget);
        expect(find.text('1\u00A0450'), findsOneWidget);
        expect(find.text('Активность'), findsOneWidget);
        expect(find.text('Активных дней: 19'), findsOneWidget);

        await tester.tap(find.text('30 дн'));
        await tester.pumpAndSettle();
        expect(find.text('Активных дней: 7'), findsOneWidget);

        await tester.tap(find.text('Всё'));
        await tester.pumpAndSettle();
        expect(find.text('Активных дней: 38'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Рост словаря'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Рост словаря'), findsOneWidget);
        expect(find.text('12 слов'), findsOneWidget);
        expect(find.text('К повторению сегодня: 2'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Грамматика'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Карта навыков'), findsOneWidget);
        expect(find.text('Грамматика'), findsOneWidget);
        expect(find.text('75%'), findsOneWidget);
      },
    );

    testWidgets('shows empty hint banner when user has no activity', (
      tester,
    ) async {
      final repo = _FakeProgressStatsRepository(
        responses: {
          ProgressPeriod.days90: Ok(
            _sampleSnapshot(
              period: ProgressPeriod.days90,
              activeDaysCount: 0,
              hasAnyActivity: false,
            ),
          ),
        },
      );
      final cubit = ProgressStatsCubit(repo);
      addTearDown(cubit.close);
      unawaited(cubit.load());

      await tester.pumpWidget(_wrapPage(cubit));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Пройдите первый урок или добавьте слова, чтобы здесь появилась динамика',
        ),
        findsOneWidget,
      );
    });

    testWidgets('renders error state and retries on button tap', (
      tester,
    ) async {
      final responses =
          <ProgressPeriod, Result<ProgressStatsSnapshot, AppFailure>>{
            ProgressPeriod.days90: Err(
              AppFailure.unexpected(uiMessageRu: 'Сбой локальной базы'),
            ),
          };
      final repo = _FakeProgressStatsRepository(responses: responses);
      final cubit = ProgressStatsCubit(repo);
      addTearDown(cubit.close);
      unawaited(cubit.load());

      await tester.pumpWidget(_wrapPage(cubit));
      await tester.pumpAndSettle();

      expect(find.text('Сбой локальной базы'), findsOneWidget);
      expect(find.text('Повторить'), findsOneWidget);

      responses[ProgressPeriod.days90] = Ok(
        _sampleSnapshot(period: ProgressPeriod.days90, activeDaysCount: 11),
      );
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();

      expect(find.text('Активных дней: 11'), findsOneWidget);
    });
  });
}
