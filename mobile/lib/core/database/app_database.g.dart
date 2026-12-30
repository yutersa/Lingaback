// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class LocalUserProfile extends Table
    with TableInfo<LocalUserProfile, LocalUserProfileData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalUserProfile(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY',
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _nativeLanguageMeta = const VerificationMeta(
    'nativeLanguage',
  );
  late final GeneratedColumn<String> nativeLanguage = GeneratedColumn<String>(
    'native_language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'ru\'',
    defaultValue: const CustomExpression('\'ru\''),
  );
  static const VerificationMeta _targetLanguageMeta = const VerificationMeta(
    'targetLanguage',
  );
  late final GeneratedColumn<String> targetLanguage = GeneratedColumn<String>(
    'target_language',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'en\'',
    defaultValue: const CustomExpression('\'en\''),
  );
  static const VerificationMeta _currentLevelMeta = const VerificationMeta(
    'currentLevel',
  );
  late final GeneratedColumn<String> currentLevel = GeneratedColumn<String>(
    'current_level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'A1\' CHECK (current_level IN (\'A1\', \'A2\', \'B1\', \'B2\', \'C1\', \'C2\'))',
    defaultValue: const CustomExpression('\'A1\''),
  );
  static const VerificationMeta _eloRatingMeta = const VerificationMeta(
    'eloRating',
  );
  late final GeneratedColumn<int> eloRating = GeneratedColumn<int>(
    'elo_rating',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints:
        'NOT NULL DEFAULT 1000 CHECK (elo_rating BETWEEN 100 AND 3000)',
    defaultValue: const CustomExpression('1000'),
  );
  static const VerificationMeta _calibrationExercisesCompletedMeta =
      const VerificationMeta('calibrationExercisesCompleted');
  late final GeneratedColumn<int> calibrationExercisesCompleted =
      GeneratedColumn<int>(
        'calibration_exercises_completed',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        $customConstraints:
            'NOT NULL DEFAULT 0 CHECK (calibration_exercises_completed >= 0)',
        defaultValue: const CustomExpression('0'),
      );
  static const VerificationMeta _heartsMeta = const VerificationMeta('hearts');
  late final GeneratedColumn<int> hearts = GeneratedColumn<int>(
    'hearts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 5 CHECK (hearts BETWEEN 0 AND 5)',
    defaultValue: const CustomExpression('5'),
  );
  static const VerificationMeta _lastHeartRegenAtMsMeta =
      const VerificationMeta('lastHeartRegenAtMs');
  late final GeneratedColumn<int> lastHeartRegenAtMs = GeneratedColumn<int>(
    'last_heart_regen_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _gemsMeta = const VerificationMeta('gems');
  late final GeneratedColumn<int> gems = GeneratedColumn<int>(
    'gems',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (gems >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _totalXpMeta = const VerificationMeta(
    'totalXp',
  );
  late final GeneratedColumn<int> totalXp = GeneratedColumn<int>(
    'total_xp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (total_xp >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _dailyXpEarnedMeta = const VerificationMeta(
    'dailyXpEarned',
  );
  late final GeneratedColumn<int> dailyXpEarned = GeneratedColumn<int>(
    'daily_xp_earned',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (daily_xp_earned >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _dailyGoalXpMeta = const VerificationMeta(
    'dailyGoalXp',
  );
  late final GeneratedColumn<int> dailyGoalXp = GeneratedColumn<int>(
    'daily_goal_xp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 50 CHECK (daily_goal_xp > 0)',
    defaultValue: const CustomExpression('50'),
  );
  static const VerificationMeta _currentStreakMeta = const VerificationMeta(
    'currentStreak',
  );
  late final GeneratedColumn<int> currentStreak = GeneratedColumn<int>(
    'current_streak',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (current_streak >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _longestStreakMeta = const VerificationMeta(
    'longestStreak',
  );
  late final GeneratedColumn<int> longestStreak = GeneratedColumn<int>(
    'longest_streak',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (longest_streak >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _lastActivityDateMeta = const VerificationMeta(
    'lastActivityDate',
  );
  late final GeneratedColumn<String> lastActivityDate = GeneratedColumn<String>(
    'last_activity_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _streakFreezesMeta = const VerificationMeta(
    'streakFreezes',
  );
  late final GeneratedColumn<int> streakFreezes = GeneratedColumn<int>(
    'streak_freezes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints:
        'NOT NULL DEFAULT 0 CHECK (streak_freezes BETWEEN 0 AND 2)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _subscriptionTierMeta = const VerificationMeta(
    'subscriptionTier',
  );
  late final GeneratedColumn<String> subscriptionTier = GeneratedColumn<String>(
    'subscription_tier',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'free\' CHECK (subscription_tier IN (\'free\', \'basic\', \'premium\'))',
    defaultValue: const CustomExpression('\'free\''),
  );
  static const VerificationMeta _preferredSrsModeMeta = const VerificationMeta(
    'preferredSrsMode',
  );
  late final GeneratedColumn<String> preferredSrsMode = GeneratedColumn<String>(
    'preferred_srs_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'fsrs6\' CHECK (preferred_srs_mode IN (\'fsrs6\', \'sm2\'))',
    defaultValue: const CustomExpression('\'fsrs6\''),
  );
  static const VerificationMeta _preferredSessionModeMeta =
      const VerificationMeta('preferredSessionMode');
  late final GeneratedColumn<String> preferredSessionMode =
      GeneratedColumn<String>(
        'preferred_session_mode',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: 'NOT NULL DEFAULT \'micro_lesson\' CHECK (preferred_session_mode IN (\'micro_lesson\', \'auto\', \'long_reading\'))',
        defaultValue: const CustomExpression('\'micro_lesson\''),
      );
  static const VerificationMeta _activePlacementSessionIdMeta =
      const VerificationMeta('activePlacementSessionId');
  late final GeneratedColumn<String> activePlacementSessionId =
      GeneratedColumn<String>(
        'active_placement_session_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: '',
      );
  static const VerificationMeta _interestsJsonMeta = const VerificationMeta(
    'interestsJson',
  );
  late final GeneratedColumn<String> interestsJson = GeneratedColumn<String>(
    'interests_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'[]\'',
    defaultValue: const CustomExpression('\'[]\''),
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    userId,
    email,
    displayName,
    nativeLanguage,
    targetLanguage,
    currentLevel,
    eloRating,
    calibrationExercisesCompleted,
    hearts,
    lastHeartRegenAtMs,
    gems,
    totalXp,
    dailyXpEarned,
    dailyGoalXp,
    currentStreak,
    longestStreak,
    lastActivityDate,
    streakFreezes,
    subscriptionTier,
    preferredSrsMode,
    preferredSessionMode,
    activePlacementSessionId,
    interestsJson,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_user_profile';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalUserProfileData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    } else if (isInserting) {
      context.missing(_emailMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('native_language')) {
      context.handle(
        _nativeLanguageMeta,
        nativeLanguage.isAcceptableOrUnknown(
          data['native_language']!,
          _nativeLanguageMeta,
        ),
      );
    }
    if (data.containsKey('target_language')) {
      context.handle(
        _targetLanguageMeta,
        targetLanguage.isAcceptableOrUnknown(
          data['target_language']!,
          _targetLanguageMeta,
        ),
      );
    }
    if (data.containsKey('current_level')) {
      context.handle(
        _currentLevelMeta,
        currentLevel.isAcceptableOrUnknown(
          data['current_level']!,
          _currentLevelMeta,
        ),
      );
    }
    if (data.containsKey('elo_rating')) {
      context.handle(
        _eloRatingMeta,
        eloRating.isAcceptableOrUnknown(data['elo_rating']!, _eloRatingMeta),
      );
    }
    if (data.containsKey('calibration_exercises_completed')) {
      context.handle(
        _calibrationExercisesCompletedMeta,
        calibrationExercisesCompleted.isAcceptableOrUnknown(
          data['calibration_exercises_completed']!,
          _calibrationExercisesCompletedMeta,
        ),
      );
    }
    if (data.containsKey('hearts')) {
      context.handle(
        _heartsMeta,
        hearts.isAcceptableOrUnknown(data['hearts']!, _heartsMeta),
      );
    }
    if (data.containsKey('last_heart_regen_at_ms')) {
      context.handle(
        _lastHeartRegenAtMsMeta,
        lastHeartRegenAtMs.isAcceptableOrUnknown(
          data['last_heart_regen_at_ms']!,
          _lastHeartRegenAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastHeartRegenAtMsMeta);
    }
    if (data.containsKey('gems')) {
      context.handle(
        _gemsMeta,
        gems.isAcceptableOrUnknown(data['gems']!, _gemsMeta),
      );
    }
    if (data.containsKey('total_xp')) {
      context.handle(
        _totalXpMeta,
        totalXp.isAcceptableOrUnknown(data['total_xp']!, _totalXpMeta),
      );
    }
    if (data.containsKey('daily_xp_earned')) {
      context.handle(
        _dailyXpEarnedMeta,
        dailyXpEarned.isAcceptableOrUnknown(
          data['daily_xp_earned']!,
          _dailyXpEarnedMeta,
        ),
      );
    }
    if (data.containsKey('daily_goal_xp')) {
      context.handle(
        _dailyGoalXpMeta,
        dailyGoalXp.isAcceptableOrUnknown(
          data['daily_goal_xp']!,
          _dailyGoalXpMeta,
        ),
      );
    }
    if (data.containsKey('current_streak')) {
      context.handle(
        _currentStreakMeta,
        currentStreak.isAcceptableOrUnknown(
          data['current_streak']!,
          _currentStreakMeta,
        ),
      );
    }
    if (data.containsKey('longest_streak')) {
      context.handle(
        _longestStreakMeta,
        longestStreak.isAcceptableOrUnknown(
          data['longest_streak']!,
          _longestStreakMeta,
        ),
      );
    }
    if (data.containsKey('last_activity_date')) {
      context.handle(
        _lastActivityDateMeta,
        lastActivityDate.isAcceptableOrUnknown(
          data['last_activity_date']!,
          _lastActivityDateMeta,
        ),
      );
    }
    if (data.containsKey('streak_freezes')) {
      context.handle(
        _streakFreezesMeta,
        streakFreezes.isAcceptableOrUnknown(
          data['streak_freezes']!,
          _streakFreezesMeta,
        ),
      );
    }
    if (data.containsKey('subscription_tier')) {
      context.handle(
        _subscriptionTierMeta,
        subscriptionTier.isAcceptableOrUnknown(
          data['subscription_tier']!,
          _subscriptionTierMeta,
        ),
      );
    }
    if (data.containsKey('preferred_srs_mode')) {
      context.handle(
        _preferredSrsModeMeta,
        preferredSrsMode.isAcceptableOrUnknown(
          data['preferred_srs_mode']!,
          _preferredSrsModeMeta,
        ),
      );
    }
    if (data.containsKey('preferred_session_mode')) {
      context.handle(
        _preferredSessionModeMeta,
        preferredSessionMode.isAcceptableOrUnknown(
          data['preferred_session_mode']!,
          _preferredSessionModeMeta,
        ),
      );
    }
    if (data.containsKey('active_placement_session_id')) {
      context.handle(
        _activePlacementSessionIdMeta,
        activePlacementSessionId.isAcceptableOrUnknown(
          data['active_placement_session_id']!,
          _activePlacementSessionIdMeta,
        ),
      );
    }
    if (data.containsKey('interests_json')) {
      context.handle(
        _interestsJsonMeta,
        interestsJson.isAcceptableOrUnknown(
          data['interests_json']!,
          _interestsJsonMeta,
        ),
      );
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId};
  @override
  LocalUserProfileData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalUserProfileData(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      ),
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      nativeLanguage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}native_language'],
      )!,
      targetLanguage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_language'],
      )!,
      currentLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}current_level'],
      )!,
      eloRating: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}elo_rating'],
      )!,
      calibrationExercisesCompleted: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}calibration_exercises_completed'],
      )!,
      hearts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hearts'],
      )!,
      lastHeartRegenAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_heart_regen_at_ms'],
      )!,
      gems: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}gems'],
      )!,
      totalXp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_xp'],
      )!,
      dailyXpEarned: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}daily_xp_earned'],
      )!,
      dailyGoalXp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}daily_goal_xp'],
      )!,
      currentStreak: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_streak'],
      )!,
      longestStreak: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}longest_streak'],
      )!,
      lastActivityDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_activity_date'],
      ),
      streakFreezes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}streak_freezes'],
      )!,
      subscriptionTier: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subscription_tier'],
      )!,
      preferredSrsMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}preferred_srs_mode'],
      )!,
      preferredSessionMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}preferred_session_mode'],
      )!,
      activePlacementSessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}active_placement_session_id'],
      ),
      interestsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}interests_json'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  LocalUserProfile createAlias(String alias) {
    return LocalUserProfile(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LocalUserProfileData extends DataClass
    implements Insertable<LocalUserProfileData> {
  final String? userId;
  final String email;
  final String displayName;
  final String nativeLanguage;
  final String targetLanguage;
  final String currentLevel;
  final int eloRating;
  final int calibrationExercisesCompleted;
  final int hearts;
  final int lastHeartRegenAtMs;
  final int gems;
  final int totalXp;
  final int dailyXpEarned;
  final int dailyGoalXp;
  final int currentStreak;
  final int longestStreak;
  final String? lastActivityDate;
  final int streakFreezes;
  final String subscriptionTier;
  final String preferredSrsMode;
  final String preferredSessionMode;
  final String? activePlacementSessionId;
  final String interestsJson;
  final int updatedAtMs;
  const LocalUserProfileData({
    this.userId,
    required this.email,
    required this.displayName,
    required this.nativeLanguage,
    required this.targetLanguage,
    required this.currentLevel,
    required this.eloRating,
    required this.calibrationExercisesCompleted,
    required this.hearts,
    required this.lastHeartRegenAtMs,
    required this.gems,
    required this.totalXp,
    required this.dailyXpEarned,
    required this.dailyGoalXp,
    required this.currentStreak,
    required this.longestStreak,
    this.lastActivityDate,
    required this.streakFreezes,
    required this.subscriptionTier,
    required this.preferredSrsMode,
    required this.preferredSessionMode,
    this.activePlacementSessionId,
    required this.interestsJson,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (!nullToAbsent || userId != null) {
      map['user_id'] = Variable<String>(userId);
    }
    map['email'] = Variable<String>(email);
    map['display_name'] = Variable<String>(displayName);
    map['native_language'] = Variable<String>(nativeLanguage);
    map['target_language'] = Variable<String>(targetLanguage);
    map['current_level'] = Variable<String>(currentLevel);
    map['elo_rating'] = Variable<int>(eloRating);
    map['calibration_exercises_completed'] = Variable<int>(
      calibrationExercisesCompleted,
    );
    map['hearts'] = Variable<int>(hearts);
    map['last_heart_regen_at_ms'] = Variable<int>(lastHeartRegenAtMs);
    map['gems'] = Variable<int>(gems);
    map['total_xp'] = Variable<int>(totalXp);
    map['daily_xp_earned'] = Variable<int>(dailyXpEarned);
    map['daily_goal_xp'] = Variable<int>(dailyGoalXp);
    map['current_streak'] = Variable<int>(currentStreak);
    map['longest_streak'] = Variable<int>(longestStreak);
    if (!nullToAbsent || lastActivityDate != null) {
      map['last_activity_date'] = Variable<String>(lastActivityDate);
    }
    map['streak_freezes'] = Variable<int>(streakFreezes);
    map['subscription_tier'] = Variable<String>(subscriptionTier);
    map['preferred_srs_mode'] = Variable<String>(preferredSrsMode);
    map['preferred_session_mode'] = Variable<String>(preferredSessionMode);
    if (!nullToAbsent || activePlacementSessionId != null) {
      map['active_placement_session_id'] = Variable<String>(
        activePlacementSessionId,
      );
    }
    map['interests_json'] = Variable<String>(interestsJson);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  LocalUserProfileCompanion toCompanion(bool nullToAbsent) {
    return LocalUserProfileCompanion(
      userId: userId == null && nullToAbsent
          ? const Value.absent()
          : Value(userId),
      email: Value(email),
      displayName: Value(displayName),
      nativeLanguage: Value(nativeLanguage),
      targetLanguage: Value(targetLanguage),
      currentLevel: Value(currentLevel),
      eloRating: Value(eloRating),
      calibrationExercisesCompleted: Value(calibrationExercisesCompleted),
      hearts: Value(hearts),
      lastHeartRegenAtMs: Value(lastHeartRegenAtMs),
      gems: Value(gems),
      totalXp: Value(totalXp),
      dailyXpEarned: Value(dailyXpEarned),
      dailyGoalXp: Value(dailyGoalXp),
      currentStreak: Value(currentStreak),
      longestStreak: Value(longestStreak),
      lastActivityDate: lastActivityDate == null && nullToAbsent
          ? const Value.absent()
          : Value(lastActivityDate),
      streakFreezes: Value(streakFreezes),
      subscriptionTier: Value(subscriptionTier),
      preferredSrsMode: Value(preferredSrsMode),
      preferredSessionMode: Value(preferredSessionMode),
      activePlacementSessionId: activePlacementSessionId == null && nullToAbsent
          ? const Value.absent()
          : Value(activePlacementSessionId),
      interestsJson: Value(interestsJson),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory LocalUserProfileData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalUserProfileData(
      userId: serializer.fromJson<String?>(json['user_id']),
      email: serializer.fromJson<String>(json['email']),
      displayName: serializer.fromJson<String>(json['display_name']),
      nativeLanguage: serializer.fromJson<String>(json['native_language']),
      targetLanguage: serializer.fromJson<String>(json['target_language']),
      currentLevel: serializer.fromJson<String>(json['current_level']),
      eloRating: serializer.fromJson<int>(json['elo_rating']),
      calibrationExercisesCompleted: serializer.fromJson<int>(
        json['calibration_exercises_completed'],
      ),
      hearts: serializer.fromJson<int>(json['hearts']),
      lastHeartRegenAtMs: serializer.fromJson<int>(
        json['last_heart_regen_at_ms'],
      ),
      gems: serializer.fromJson<int>(json['gems']),
      totalXp: serializer.fromJson<int>(json['total_xp']),
      dailyXpEarned: serializer.fromJson<int>(json['daily_xp_earned']),
      dailyGoalXp: serializer.fromJson<int>(json['daily_goal_xp']),
      currentStreak: serializer.fromJson<int>(json['current_streak']),
      longestStreak: serializer.fromJson<int>(json['longest_streak']),
      lastActivityDate: serializer.fromJson<String?>(
        json['last_activity_date'],
      ),
      streakFreezes: serializer.fromJson<int>(json['streak_freezes']),
      subscriptionTier: serializer.fromJson<String>(json['subscription_tier']),
      preferredSrsMode: serializer.fromJson<String>(json['preferred_srs_mode']),
      preferredSessionMode: serializer.fromJson<String>(
        json['preferred_session_mode'],
      ),
      activePlacementSessionId: serializer.fromJson<String?>(
        json['active_placement_session_id'],
      ),
      interestsJson: serializer.fromJson<String>(json['interests_json']),
      updatedAtMs: serializer.fromJson<int>(json['updated_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'user_id': serializer.toJson<String?>(userId),
      'email': serializer.toJson<String>(email),
      'display_name': serializer.toJson<String>(displayName),
      'native_language': serializer.toJson<String>(nativeLanguage),
      'target_language': serializer.toJson<String>(targetLanguage),
      'current_level': serializer.toJson<String>(currentLevel),
      'elo_rating': serializer.toJson<int>(eloRating),
      'calibration_exercises_completed': serializer.toJson<int>(
        calibrationExercisesCompleted,
      ),
      'hearts': serializer.toJson<int>(hearts),
      'last_heart_regen_at_ms': serializer.toJson<int>(lastHeartRegenAtMs),
      'gems': serializer.toJson<int>(gems),
      'total_xp': serializer.toJson<int>(totalXp),
      'daily_xp_earned': serializer.toJson<int>(dailyXpEarned),
      'daily_goal_xp': serializer.toJson<int>(dailyGoalXp),
      'current_streak': serializer.toJson<int>(currentStreak),
      'longest_streak': serializer.toJson<int>(longestStreak),
      'last_activity_date': serializer.toJson<String?>(lastActivityDate),
      'streak_freezes': serializer.toJson<int>(streakFreezes),
      'subscription_tier': serializer.toJson<String>(subscriptionTier),
      'preferred_srs_mode': serializer.toJson<String>(preferredSrsMode),
      'preferred_session_mode': serializer.toJson<String>(preferredSessionMode),
      'active_placement_session_id': serializer.toJson<String?>(
        activePlacementSessionId,
      ),
      'interests_json': serializer.toJson<String>(interestsJson),
      'updated_at_ms': serializer.toJson<int>(updatedAtMs),
    };
  }

  LocalUserProfileData copyWith({
    Value<String?> userId = const Value.absent(),
    String? email,
    String? displayName,
    String? nativeLanguage,
    String? targetLanguage,
    String? currentLevel,
    int? eloRating,
    int? calibrationExercisesCompleted,
    int? hearts,
    int? lastHeartRegenAtMs,
    int? gems,
    int? totalXp,
    int? dailyXpEarned,
    int? dailyGoalXp,
    int? currentStreak,
    int? longestStreak,
    Value<String?> lastActivityDate = const Value.absent(),
    int? streakFreezes,
    String? subscriptionTier,
    String? preferredSrsMode,
    String? preferredSessionMode,
    Value<String?> activePlacementSessionId = const Value.absent(),
    String? interestsJson,
    int? updatedAtMs,
  }) => LocalUserProfileData(
    userId: userId.present ? userId.value : this.userId,
    email: email ?? this.email,
    displayName: displayName ?? this.displayName,
    nativeLanguage: nativeLanguage ?? this.nativeLanguage,
    targetLanguage: targetLanguage ?? this.targetLanguage,
    currentLevel: currentLevel ?? this.currentLevel,
    eloRating: eloRating ?? this.eloRating,
    calibrationExercisesCompleted:
        calibrationExercisesCompleted ?? this.calibrationExercisesCompleted,
    hearts: hearts ?? this.hearts,
    lastHeartRegenAtMs: lastHeartRegenAtMs ?? this.lastHeartRegenAtMs,
    gems: gems ?? this.gems,
    totalXp: totalXp ?? this.totalXp,
    dailyXpEarned: dailyXpEarned ?? this.dailyXpEarned,
    dailyGoalXp: dailyGoalXp ?? this.dailyGoalXp,
    currentStreak: currentStreak ?? this.currentStreak,
    longestStreak: longestStreak ?? this.longestStreak,
    lastActivityDate: lastActivityDate.present
        ? lastActivityDate.value
        : this.lastActivityDate,
    streakFreezes: streakFreezes ?? this.streakFreezes,
    subscriptionTier: subscriptionTier ?? this.subscriptionTier,
    preferredSrsMode: preferredSrsMode ?? this.preferredSrsMode,
    preferredSessionMode: preferredSessionMode ?? this.preferredSessionMode,
    activePlacementSessionId: activePlacementSessionId.present
        ? activePlacementSessionId.value
        : this.activePlacementSessionId,
    interestsJson: interestsJson ?? this.interestsJson,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  LocalUserProfileData copyWithCompanion(LocalUserProfileCompanion data) {
    return LocalUserProfileData(
      userId: data.userId.present ? data.userId.value : this.userId,
      email: data.email.present ? data.email.value : this.email,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      nativeLanguage: data.nativeLanguage.present
          ? data.nativeLanguage.value
          : this.nativeLanguage,
      targetLanguage: data.targetLanguage.present
          ? data.targetLanguage.value
          : this.targetLanguage,
      currentLevel: data.currentLevel.present
          ? data.currentLevel.value
          : this.currentLevel,
      eloRating: data.eloRating.present ? data.eloRating.value : this.eloRating,
      calibrationExercisesCompleted: data.calibrationExercisesCompleted.present
          ? data.calibrationExercisesCompleted.value
          : this.calibrationExercisesCompleted,
      hearts: data.hearts.present ? data.hearts.value : this.hearts,
      lastHeartRegenAtMs: data.lastHeartRegenAtMs.present
          ? data.lastHeartRegenAtMs.value
          : this.lastHeartRegenAtMs,
      gems: data.gems.present ? data.gems.value : this.gems,
      totalXp: data.totalXp.present ? data.totalXp.value : this.totalXp,
      dailyXpEarned: data.dailyXpEarned.present
          ? data.dailyXpEarned.value
          : this.dailyXpEarned,
      dailyGoalXp: data.dailyGoalXp.present
          ? data.dailyGoalXp.value
          : this.dailyGoalXp,
      currentStreak: data.currentStreak.present
          ? data.currentStreak.value
          : this.currentStreak,
      longestStreak: data.longestStreak.present
          ? data.longestStreak.value
          : this.longestStreak,
      lastActivityDate: data.lastActivityDate.present
          ? data.lastActivityDate.value
          : this.lastActivityDate,
      streakFreezes: data.streakFreezes.present
          ? data.streakFreezes.value
          : this.streakFreezes,
      subscriptionTier: data.subscriptionTier.present
          ? data.subscriptionTier.value
          : this.subscriptionTier,
      preferredSrsMode: data.preferredSrsMode.present
          ? data.preferredSrsMode.value
          : this.preferredSrsMode,
      preferredSessionMode: data.preferredSessionMode.present
          ? data.preferredSessionMode.value
          : this.preferredSessionMode,
      activePlacementSessionId: data.activePlacementSessionId.present
          ? data.activePlacementSessionId.value
          : this.activePlacementSessionId,
      interestsJson: data.interestsJson.present
          ? data.interestsJson.value
          : this.interestsJson,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalUserProfileData(')
          ..write('userId: $userId, ')
          ..write('email: $email, ')
          ..write('displayName: $displayName, ')
          ..write('nativeLanguage: $nativeLanguage, ')
          ..write('targetLanguage: $targetLanguage, ')
          ..write('currentLevel: $currentLevel, ')
          ..write('eloRating: $eloRating, ')
          ..write(
            'calibrationExercisesCompleted: $calibrationExercisesCompleted, ',
          )
          ..write('hearts: $hearts, ')
          ..write('lastHeartRegenAtMs: $lastHeartRegenAtMs, ')
          ..write('gems: $gems, ')
          ..write('totalXp: $totalXp, ')
          ..write('dailyXpEarned: $dailyXpEarned, ')
          ..write('dailyGoalXp: $dailyGoalXp, ')
          ..write('currentStreak: $currentStreak, ')
          ..write('longestStreak: $longestStreak, ')
          ..write('lastActivityDate: $lastActivityDate, ')
          ..write('streakFreezes: $streakFreezes, ')
          ..write('subscriptionTier: $subscriptionTier, ')
          ..write('preferredSrsMode: $preferredSrsMode, ')
          ..write('preferredSessionMode: $preferredSessionMode, ')
          ..write('activePlacementSessionId: $activePlacementSessionId, ')
          ..write('interestsJson: $interestsJson, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    userId,
    email,
    displayName,
    nativeLanguage,
    targetLanguage,
    currentLevel,
    eloRating,
    calibrationExercisesCompleted,
    hearts,
    lastHeartRegenAtMs,
    gems,
    totalXp,
    dailyXpEarned,
    dailyGoalXp,
    currentStreak,
    longestStreak,
    lastActivityDate,
    streakFreezes,
    subscriptionTier,
    preferredSrsMode,
    preferredSessionMode,
    activePlacementSessionId,
    interestsJson,
    updatedAtMs,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalUserProfileData &&
          other.userId == this.userId &&
          other.email == this.email &&
          other.displayName == this.displayName &&
          other.nativeLanguage == this.nativeLanguage &&
          other.targetLanguage == this.targetLanguage &&
          other.currentLevel == this.currentLevel &&
          other.eloRating == this.eloRating &&
          other.calibrationExercisesCompleted ==
              this.calibrationExercisesCompleted &&
          other.hearts == this.hearts &&
          other.lastHeartRegenAtMs == this.lastHeartRegenAtMs &&
          other.gems == this.gems &&
          other.totalXp == this.totalXp &&
          other.dailyXpEarned == this.dailyXpEarned &&
          other.dailyGoalXp == this.dailyGoalXp &&
          other.currentStreak == this.currentStreak &&
          other.longestStreak == this.longestStreak &&
          other.lastActivityDate == this.lastActivityDate &&
          other.streakFreezes == this.streakFreezes &&
          other.subscriptionTier == this.subscriptionTier &&
          other.preferredSrsMode == this.preferredSrsMode &&
          other.preferredSessionMode == this.preferredSessionMode &&
          other.activePlacementSessionId == this.activePlacementSessionId &&
          other.interestsJson == this.interestsJson &&
          other.updatedAtMs == this.updatedAtMs);
}

class LocalUserProfileCompanion extends UpdateCompanion<LocalUserProfileData> {
  final Value<String?> userId;
  final Value<String> email;
  final Value<String> displayName;
  final Value<String> nativeLanguage;
  final Value<String> targetLanguage;
  final Value<String> currentLevel;
  final Value<int> eloRating;
  final Value<int> calibrationExercisesCompleted;
  final Value<int> hearts;
  final Value<int> lastHeartRegenAtMs;
  final Value<int> gems;
  final Value<int> totalXp;
  final Value<int> dailyXpEarned;
  final Value<int> dailyGoalXp;
  final Value<int> currentStreak;
  final Value<int> longestStreak;
  final Value<String?> lastActivityDate;
  final Value<int> streakFreezes;
  final Value<String> subscriptionTier;
  final Value<String> preferredSrsMode;
  final Value<String> preferredSessionMode;
  final Value<String?> activePlacementSessionId;
  final Value<String> interestsJson;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const LocalUserProfileCompanion({
    this.userId = const Value.absent(),
    this.email = const Value.absent(),
    this.displayName = const Value.absent(),
    this.nativeLanguage = const Value.absent(),
    this.targetLanguage = const Value.absent(),
    this.currentLevel = const Value.absent(),
    this.eloRating = const Value.absent(),
    this.calibrationExercisesCompleted = const Value.absent(),
    this.hearts = const Value.absent(),
    this.lastHeartRegenAtMs = const Value.absent(),
    this.gems = const Value.absent(),
    this.totalXp = const Value.absent(),
    this.dailyXpEarned = const Value.absent(),
    this.dailyGoalXp = const Value.absent(),
    this.currentStreak = const Value.absent(),
    this.longestStreak = const Value.absent(),
    this.lastActivityDate = const Value.absent(),
    this.streakFreezes = const Value.absent(),
    this.subscriptionTier = const Value.absent(),
    this.preferredSrsMode = const Value.absent(),
    this.preferredSessionMode = const Value.absent(),
    this.activePlacementSessionId = const Value.absent(),
    this.interestsJson = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalUserProfileCompanion.insert({
    this.userId = const Value.absent(),
    required String email,
    required String displayName,
    this.nativeLanguage = const Value.absent(),
    this.targetLanguage = const Value.absent(),
    this.currentLevel = const Value.absent(),
    this.eloRating = const Value.absent(),
    this.calibrationExercisesCompleted = const Value.absent(),
    this.hearts = const Value.absent(),
    required int lastHeartRegenAtMs,
    this.gems = const Value.absent(),
    this.totalXp = const Value.absent(),
    this.dailyXpEarned = const Value.absent(),
    this.dailyGoalXp = const Value.absent(),
    this.currentStreak = const Value.absent(),
    this.longestStreak = const Value.absent(),
    this.lastActivityDate = const Value.absent(),
    this.streakFreezes = const Value.absent(),
    this.subscriptionTier = const Value.absent(),
    this.preferredSrsMode = const Value.absent(),
    this.preferredSessionMode = const Value.absent(),
    this.activePlacementSessionId = const Value.absent(),
    this.interestsJson = const Value.absent(),
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  }) : email = Value(email),
       displayName = Value(displayName),
       lastHeartRegenAtMs = Value(lastHeartRegenAtMs),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<LocalUserProfileData> custom({
    Expression<String>? userId,
    Expression<String>? email,
    Expression<String>? displayName,
    Expression<String>? nativeLanguage,
    Expression<String>? targetLanguage,
    Expression<String>? currentLevel,
    Expression<int>? eloRating,
    Expression<int>? calibrationExercisesCompleted,
    Expression<int>? hearts,
    Expression<int>? lastHeartRegenAtMs,
    Expression<int>? gems,
    Expression<int>? totalXp,
    Expression<int>? dailyXpEarned,
    Expression<int>? dailyGoalXp,
    Expression<int>? currentStreak,
    Expression<int>? longestStreak,
    Expression<String>? lastActivityDate,
    Expression<int>? streakFreezes,
    Expression<String>? subscriptionTier,
    Expression<String>? preferredSrsMode,
    Expression<String>? preferredSessionMode,
    Expression<String>? activePlacementSessionId,
    Expression<String>? interestsJson,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (email != null) 'email': email,
      if (displayName != null) 'display_name': displayName,
      if (nativeLanguage != null) 'native_language': nativeLanguage,
      if (targetLanguage != null) 'target_language': targetLanguage,
      if (currentLevel != null) 'current_level': currentLevel,
      if (eloRating != null) 'elo_rating': eloRating,
      if (calibrationExercisesCompleted != null)
        'calibration_exercises_completed': calibrationExercisesCompleted,
      if (hearts != null) 'hearts': hearts,
      if (lastHeartRegenAtMs != null)
        'last_heart_regen_at_ms': lastHeartRegenAtMs,
      if (gems != null) 'gems': gems,
      if (totalXp != null) 'total_xp': totalXp,
      if (dailyXpEarned != null) 'daily_xp_earned': dailyXpEarned,
      if (dailyGoalXp != null) 'daily_goal_xp': dailyGoalXp,
      if (currentStreak != null) 'current_streak': currentStreak,
      if (longestStreak != null) 'longest_streak': longestStreak,
      if (lastActivityDate != null) 'last_activity_date': lastActivityDate,
      if (streakFreezes != null) 'streak_freezes': streakFreezes,
      if (subscriptionTier != null) 'subscription_tier': subscriptionTier,
      if (preferredSrsMode != null) 'preferred_srs_mode': preferredSrsMode,
      if (preferredSessionMode != null)
        'preferred_session_mode': preferredSessionMode,
      if (activePlacementSessionId != null)
        'active_placement_session_id': activePlacementSessionId,
      if (interestsJson != null) 'interests_json': interestsJson,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalUserProfileCompanion copyWith({
    Value<String?>? userId,
    Value<String>? email,
    Value<String>? displayName,
    Value<String>? nativeLanguage,
    Value<String>? targetLanguage,
    Value<String>? currentLevel,
    Value<int>? eloRating,
    Value<int>? calibrationExercisesCompleted,
    Value<int>? hearts,
    Value<int>? lastHeartRegenAtMs,
    Value<int>? gems,
    Value<int>? totalXp,
    Value<int>? dailyXpEarned,
    Value<int>? dailyGoalXp,
    Value<int>? currentStreak,
    Value<int>? longestStreak,
    Value<String?>? lastActivityDate,
    Value<int>? streakFreezes,
    Value<String>? subscriptionTier,
    Value<String>? preferredSrsMode,
    Value<String>? preferredSessionMode,
    Value<String?>? activePlacementSessionId,
    Value<String>? interestsJson,
    Value<int>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return LocalUserProfileCompanion(
      userId: userId ?? this.userId,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      nativeLanguage: nativeLanguage ?? this.nativeLanguage,
      targetLanguage: targetLanguage ?? this.targetLanguage,
      currentLevel: currentLevel ?? this.currentLevel,
      eloRating: eloRating ?? this.eloRating,
      calibrationExercisesCompleted:
          calibrationExercisesCompleted ?? this.calibrationExercisesCompleted,
      hearts: hearts ?? this.hearts,
      lastHeartRegenAtMs: lastHeartRegenAtMs ?? this.lastHeartRegenAtMs,
      gems: gems ?? this.gems,
      totalXp: totalXp ?? this.totalXp,
      dailyXpEarned: dailyXpEarned ?? this.dailyXpEarned,
      dailyGoalXp: dailyGoalXp ?? this.dailyGoalXp,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      lastActivityDate: lastActivityDate ?? this.lastActivityDate,
      streakFreezes: streakFreezes ?? this.streakFreezes,
      subscriptionTier: subscriptionTier ?? this.subscriptionTier,
      preferredSrsMode: preferredSrsMode ?? this.preferredSrsMode,
      preferredSessionMode: preferredSessionMode ?? this.preferredSessionMode,
      activePlacementSessionId:
          activePlacementSessionId ?? this.activePlacementSessionId,
      interestsJson: interestsJson ?? this.interestsJson,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (nativeLanguage.present) {
      map['native_language'] = Variable<String>(nativeLanguage.value);
    }
    if (targetLanguage.present) {
      map['target_language'] = Variable<String>(targetLanguage.value);
    }
    if (currentLevel.present) {
      map['current_level'] = Variable<String>(currentLevel.value);
    }
    if (eloRating.present) {
      map['elo_rating'] = Variable<int>(eloRating.value);
    }
    if (calibrationExercisesCompleted.present) {
      map['calibration_exercises_completed'] = Variable<int>(
        calibrationExercisesCompleted.value,
      );
    }
    if (hearts.present) {
      map['hearts'] = Variable<int>(hearts.value);
    }
    if (lastHeartRegenAtMs.present) {
      map['last_heart_regen_at_ms'] = Variable<int>(lastHeartRegenAtMs.value);
    }
    if (gems.present) {
      map['gems'] = Variable<int>(gems.value);
    }
    if (totalXp.present) {
      map['total_xp'] = Variable<int>(totalXp.value);
    }
    if (dailyXpEarned.present) {
      map['daily_xp_earned'] = Variable<int>(dailyXpEarned.value);
    }
    if (dailyGoalXp.present) {
      map['daily_goal_xp'] = Variable<int>(dailyGoalXp.value);
    }
    if (currentStreak.present) {
      map['current_streak'] = Variable<int>(currentStreak.value);
    }
    if (longestStreak.present) {
      map['longest_streak'] = Variable<int>(longestStreak.value);
    }
    if (lastActivityDate.present) {
      map['last_activity_date'] = Variable<String>(lastActivityDate.value);
    }
    if (streakFreezes.present) {
      map['streak_freezes'] = Variable<int>(streakFreezes.value);
    }
    if (subscriptionTier.present) {
      map['subscription_tier'] = Variable<String>(subscriptionTier.value);
    }
    if (preferredSrsMode.present) {
      map['preferred_srs_mode'] = Variable<String>(preferredSrsMode.value);
    }
    if (preferredSessionMode.present) {
      map['preferred_session_mode'] = Variable<String>(
        preferredSessionMode.value,
      );
    }
    if (activePlacementSessionId.present) {
      map['active_placement_session_id'] = Variable<String>(
        activePlacementSessionId.value,
      );
    }
    if (interestsJson.present) {
      map['interests_json'] = Variable<String>(interestsJson.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalUserProfileCompanion(')
          ..write('userId: $userId, ')
          ..write('email: $email, ')
          ..write('displayName: $displayName, ')
          ..write('nativeLanguage: $nativeLanguage, ')
          ..write('targetLanguage: $targetLanguage, ')
          ..write('currentLevel: $currentLevel, ')
          ..write('eloRating: $eloRating, ')
          ..write(
            'calibrationExercisesCompleted: $calibrationExercisesCompleted, ',
          )
          ..write('hearts: $hearts, ')
          ..write('lastHeartRegenAtMs: $lastHeartRegenAtMs, ')
          ..write('gems: $gems, ')
          ..write('totalXp: $totalXp, ')
          ..write('dailyXpEarned: $dailyXpEarned, ')
          ..write('dailyGoalXp: $dailyGoalXp, ')
          ..write('currentStreak: $currentStreak, ')
          ..write('longestStreak: $longestStreak, ')
          ..write('lastActivityDate: $lastActivityDate, ')
          ..write('streakFreezes: $streakFreezes, ')
          ..write('subscriptionTier: $subscriptionTier, ')
          ..write('preferredSrsMode: $preferredSrsMode, ')
          ..write('preferredSessionMode: $preferredSessionMode, ')
          ..write('activePlacementSessionId: $activePlacementSessionId, ')
          ..write('interestsJson: $interestsJson, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalVocabItems extends Table
    with TableInfo<LocalVocabItems, LocalVocabItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalVocabItems(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY',
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE',
  );
  static const VerificationMeta _wordMeta = const VerificationMeta('word');
  late final GeneratedColumn<String> word = GeneratedColumn<String>(
    'word',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _translationMeta = const VerificationMeta(
    'translation',
  );
  late final GeneratedColumn<String> translation = GeneratedColumn<String>(
    'translation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _contextSentenceMeta = const VerificationMeta(
    'contextSentence',
  );
  late final GeneratedColumn<String> contextSentence = GeneratedColumn<String>(
    'context_sentence',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _stabilityMeta = const VerificationMeta(
    'stability',
  );
  late final GeneratedColumn<double> stability = GeneratedColumn<double>(
    'stability',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0.4 CHECK (stability > 0.0)',
    defaultValue: const CustomExpression('0.4'),
  );
  static const VerificationMeta _difficultyFsrsMeta = const VerificationMeta(
    'difficultyFsrs',
  );
  late final GeneratedColumn<double> difficultyFsrs = GeneratedColumn<double>(
    'difficulty_fsrs',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints:
        'NOT NULL DEFAULT 5.0 CHECK (difficulty_fsrs BETWEEN 1.0 AND 10.0)',
    defaultValue: const CustomExpression('5.0'),
  );
  static const VerificationMeta _easinessFactorMeta = const VerificationMeta(
    'easinessFactor',
  );
  late final GeneratedColumn<double> easinessFactor = GeneratedColumn<double>(
    'easiness_factor',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 2.5 CHECK (easiness_factor >= 1.3)',
    defaultValue: const CustomExpression('2.5'),
  );
  static const VerificationMeta _intervalDaysMeta = const VerificationMeta(
    'intervalDays',
  );
  late final GeneratedColumn<int> intervalDays = GeneratedColumn<int>(
    'interval_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (interval_days >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _repetitionMeta = const VerificationMeta(
    'repetition',
  );
  late final GeneratedColumn<int> repetition = GeneratedColumn<int>(
    'repetition',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (repetition >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _lapseCountMeta = const VerificationMeta(
    'lapseCount',
  );
  late final GeneratedColumn<int> lapseCount = GeneratedColumn<int>(
    'lapse_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (lapse_count >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _consecutiveFailuresMeta =
      const VerificationMeta('consecutiveFailures');
  late final GeneratedColumn<int> consecutiveFailures = GeneratedColumn<int>(
    'consecutive_failures',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (consecutive_failures >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _isLeechMeta = const VerificationMeta(
    'isLeech',
  );
  late final GeneratedColumn<int> isLeech = GeneratedColumn<int>(
    'is_leech',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (is_leech IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _lastReviewedAtMsMeta = const VerificationMeta(
    'lastReviewedAtMs',
  );
  late final GeneratedColumn<int> lastReviewedAtMs = GeneratedColumn<int>(
    'last_reviewed_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _nextReviewAtMsMeta = const VerificationMeta(
    'nextReviewAtMs',
  );
  late final GeneratedColumn<int> nextReviewAtMs = GeneratedColumn<int>(
    'next_review_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'synced\' CHECK (sync_status IN (\'pending\', \'synced\', \'failed\'))',
    defaultValue: const CustomExpression('\'synced\''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    word,
    translation,
    contextSentence,
    stability,
    difficultyFsrs,
    easinessFactor,
    intervalDays,
    repetition,
    lapseCount,
    consecutiveFailures,
    isLeech,
    lastReviewedAtMs,
    nextReviewAtMs,
    updatedAtMs,
    syncStatus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_vocab_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalVocabItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('word')) {
      context.handle(
        _wordMeta,
        word.isAcceptableOrUnknown(data['word']!, _wordMeta),
      );
    } else if (isInserting) {
      context.missing(_wordMeta);
    }
    if (data.containsKey('translation')) {
      context.handle(
        _translationMeta,
        translation.isAcceptableOrUnknown(
          data['translation']!,
          _translationMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_translationMeta);
    }
    if (data.containsKey('context_sentence')) {
      context.handle(
        _contextSentenceMeta,
        contextSentence.isAcceptableOrUnknown(
          data['context_sentence']!,
          _contextSentenceMeta,
        ),
      );
    }
    if (data.containsKey('stability')) {
      context.handle(
        _stabilityMeta,
        stability.isAcceptableOrUnknown(data['stability']!, _stabilityMeta),
      );
    }
    if (data.containsKey('difficulty_fsrs')) {
      context.handle(
        _difficultyFsrsMeta,
        difficultyFsrs.isAcceptableOrUnknown(
          data['difficulty_fsrs']!,
          _difficultyFsrsMeta,
        ),
      );
    }
    if (data.containsKey('easiness_factor')) {
      context.handle(
        _easinessFactorMeta,
        easinessFactor.isAcceptableOrUnknown(
          data['easiness_factor']!,
          _easinessFactorMeta,
        ),
      );
    }
    if (data.containsKey('interval_days')) {
      context.handle(
        _intervalDaysMeta,
        intervalDays.isAcceptableOrUnknown(
          data['interval_days']!,
          _intervalDaysMeta,
        ),
      );
    }
    if (data.containsKey('repetition')) {
      context.handle(
        _repetitionMeta,
        repetition.isAcceptableOrUnknown(data['repetition']!, _repetitionMeta),
      );
    }
    if (data.containsKey('lapse_count')) {
      context.handle(
        _lapseCountMeta,
        lapseCount.isAcceptableOrUnknown(data['lapse_count']!, _lapseCountMeta),
      );
    }
    if (data.containsKey('consecutive_failures')) {
      context.handle(
        _consecutiveFailuresMeta,
        consecutiveFailures.isAcceptableOrUnknown(
          data['consecutive_failures']!,
          _consecutiveFailuresMeta,
        ),
      );
    }
    if (data.containsKey('is_leech')) {
      context.handle(
        _isLeechMeta,
        isLeech.isAcceptableOrUnknown(data['is_leech']!, _isLeechMeta),
      );
    }
    if (data.containsKey('last_reviewed_at_ms')) {
      context.handle(
        _lastReviewedAtMsMeta,
        lastReviewedAtMs.isAcceptableOrUnknown(
          data['last_reviewed_at_ms']!,
          _lastReviewedAtMsMeta,
        ),
      );
    }
    if (data.containsKey('next_review_at_ms')) {
      context.handle(
        _nextReviewAtMsMeta,
        nextReviewAtMs.isAcceptableOrUnknown(
          data['next_review_at_ms']!,
          _nextReviewAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nextReviewAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {userId, word},
  ];
  @override
  LocalVocabItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalVocabItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      ),
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      word: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}word'],
      )!,
      translation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}translation'],
      )!,
      contextSentence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}context_sentence'],
      ),
      stability: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}stability'],
      )!,
      difficultyFsrs: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}difficulty_fsrs'],
      )!,
      easinessFactor: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}easiness_factor'],
      )!,
      intervalDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interval_days'],
      )!,
      repetition: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}repetition'],
      )!,
      lapseCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}lapse_count'],
      )!,
      consecutiveFailures: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}consecutive_failures'],
      )!,
      isLeech: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_leech'],
      )!,
      lastReviewedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_reviewed_at_ms'],
      ),
      nextReviewAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_review_at_ms'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
    );
  }

  @override
  LocalVocabItems createAlias(String alias) {
    return LocalVocabItems(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const ['UNIQUE (user_id, word)'];
  @override
  bool get dontWriteConstraints => true;
}

class LocalVocabItem extends DataClass implements Insertable<LocalVocabItem> {
  final String? id;
  final String userId;
  final String word;
  final String translation;
  final String? contextSentence;
  final double stability;
  final double difficultyFsrs;
  final double easinessFactor;
  final int intervalDays;
  final int repetition;
  final int lapseCount;
  final int consecutiveFailures;
  final int isLeech;
  final int? lastReviewedAtMs;
  final int nextReviewAtMs;
  final int updatedAtMs;
  final String syncStatus;
  const LocalVocabItem({
    this.id,
    required this.userId,
    required this.word,
    required this.translation,
    this.contextSentence,
    required this.stability,
    required this.difficultyFsrs,
    required this.easinessFactor,
    required this.intervalDays,
    required this.repetition,
    required this.lapseCount,
    required this.consecutiveFailures,
    required this.isLeech,
    this.lastReviewedAtMs,
    required this.nextReviewAtMs,
    required this.updatedAtMs,
    required this.syncStatus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (!nullToAbsent || id != null) {
      map['id'] = Variable<String>(id);
    }
    map['user_id'] = Variable<String>(userId);
    map['word'] = Variable<String>(word);
    map['translation'] = Variable<String>(translation);
    if (!nullToAbsent || contextSentence != null) {
      map['context_sentence'] = Variable<String>(contextSentence);
    }
    map['stability'] = Variable<double>(stability);
    map['difficulty_fsrs'] = Variable<double>(difficultyFsrs);
    map['easiness_factor'] = Variable<double>(easinessFactor);
    map['interval_days'] = Variable<int>(intervalDays);
    map['repetition'] = Variable<int>(repetition);
    map['lapse_count'] = Variable<int>(lapseCount);
    map['consecutive_failures'] = Variable<int>(consecutiveFailures);
    map['is_leech'] = Variable<int>(isLeech);
    if (!nullToAbsent || lastReviewedAtMs != null) {
      map['last_reviewed_at_ms'] = Variable<int>(lastReviewedAtMs);
    }
    map['next_review_at_ms'] = Variable<int>(nextReviewAtMs);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    map['sync_status'] = Variable<String>(syncStatus);
    return map;
  }

  LocalVocabItemsCompanion toCompanion(bool nullToAbsent) {
    return LocalVocabItemsCompanion(
      id: id == null && nullToAbsent ? const Value.absent() : Value(id),
      userId: Value(userId),
      word: Value(word),
      translation: Value(translation),
      contextSentence: contextSentence == null && nullToAbsent
          ? const Value.absent()
          : Value(contextSentence),
      stability: Value(stability),
      difficultyFsrs: Value(difficultyFsrs),
      easinessFactor: Value(easinessFactor),
      intervalDays: Value(intervalDays),
      repetition: Value(repetition),
      lapseCount: Value(lapseCount),
      consecutiveFailures: Value(consecutiveFailures),
      isLeech: Value(isLeech),
      lastReviewedAtMs: lastReviewedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastReviewedAtMs),
      nextReviewAtMs: Value(nextReviewAtMs),
      updatedAtMs: Value(updatedAtMs),
      syncStatus: Value(syncStatus),
    );
  }

  factory LocalVocabItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalVocabItem(
      id: serializer.fromJson<String?>(json['id']),
      userId: serializer.fromJson<String>(json['user_id']),
      word: serializer.fromJson<String>(json['word']),
      translation: serializer.fromJson<String>(json['translation']),
      contextSentence: serializer.fromJson<String?>(json['context_sentence']),
      stability: serializer.fromJson<double>(json['stability']),
      difficultyFsrs: serializer.fromJson<double>(json['difficulty_fsrs']),
      easinessFactor: serializer.fromJson<double>(json['easiness_factor']),
      intervalDays: serializer.fromJson<int>(json['interval_days']),
      repetition: serializer.fromJson<int>(json['repetition']),
      lapseCount: serializer.fromJson<int>(json['lapse_count']),
      consecutiveFailures: serializer.fromJson<int>(
        json['consecutive_failures'],
      ),
      isLeech: serializer.fromJson<int>(json['is_leech']),
      lastReviewedAtMs: serializer.fromJson<int?>(json['last_reviewed_at_ms']),
      nextReviewAtMs: serializer.fromJson<int>(json['next_review_at_ms']),
      updatedAtMs: serializer.fromJson<int>(json['updated_at_ms']),
      syncStatus: serializer.fromJson<String>(json['sync_status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String?>(id),
      'user_id': serializer.toJson<String>(userId),
      'word': serializer.toJson<String>(word),
      'translation': serializer.toJson<String>(translation),
      'context_sentence': serializer.toJson<String?>(contextSentence),
      'stability': serializer.toJson<double>(stability),
      'difficulty_fsrs': serializer.toJson<double>(difficultyFsrs),
      'easiness_factor': serializer.toJson<double>(easinessFactor),
      'interval_days': serializer.toJson<int>(intervalDays),
      'repetition': serializer.toJson<int>(repetition),
      'lapse_count': serializer.toJson<int>(lapseCount),
      'consecutive_failures': serializer.toJson<int>(consecutiveFailures),
      'is_leech': serializer.toJson<int>(isLeech),
      'last_reviewed_at_ms': serializer.toJson<int?>(lastReviewedAtMs),
      'next_review_at_ms': serializer.toJson<int>(nextReviewAtMs),
      'updated_at_ms': serializer.toJson<int>(updatedAtMs),
      'sync_status': serializer.toJson<String>(syncStatus),
    };
  }

  LocalVocabItem copyWith({
    Value<String?> id = const Value.absent(),
    String? userId,
    String? word,
    String? translation,
    Value<String?> contextSentence = const Value.absent(),
    double? stability,
    double? difficultyFsrs,
    double? easinessFactor,
    int? intervalDays,
    int? repetition,
    int? lapseCount,
    int? consecutiveFailures,
    int? isLeech,
    Value<int?> lastReviewedAtMs = const Value.absent(),
    int? nextReviewAtMs,
    int? updatedAtMs,
    String? syncStatus,
  }) => LocalVocabItem(
    id: id.present ? id.value : this.id,
    userId: userId ?? this.userId,
    word: word ?? this.word,
    translation: translation ?? this.translation,
    contextSentence: contextSentence.present
        ? contextSentence.value
        : this.contextSentence,
    stability: stability ?? this.stability,
    difficultyFsrs: difficultyFsrs ?? this.difficultyFsrs,
    easinessFactor: easinessFactor ?? this.easinessFactor,
    intervalDays: intervalDays ?? this.intervalDays,
    repetition: repetition ?? this.repetition,
    lapseCount: lapseCount ?? this.lapseCount,
    consecutiveFailures: consecutiveFailures ?? this.consecutiveFailures,
    isLeech: isLeech ?? this.isLeech,
    lastReviewedAtMs: lastReviewedAtMs.present
        ? lastReviewedAtMs.value
        : this.lastReviewedAtMs,
    nextReviewAtMs: nextReviewAtMs ?? this.nextReviewAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    syncStatus: syncStatus ?? this.syncStatus,
  );
  LocalVocabItem copyWithCompanion(LocalVocabItemsCompanion data) {
    return LocalVocabItem(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      word: data.word.present ? data.word.value : this.word,
      translation: data.translation.present
          ? data.translation.value
          : this.translation,
      contextSentence: data.contextSentence.present
          ? data.contextSentence.value
          : this.contextSentence,
      stability: data.stability.present ? data.stability.value : this.stability,
      difficultyFsrs: data.difficultyFsrs.present
          ? data.difficultyFsrs.value
          : this.difficultyFsrs,
      easinessFactor: data.easinessFactor.present
          ? data.easinessFactor.value
          : this.easinessFactor,
      intervalDays: data.intervalDays.present
          ? data.intervalDays.value
          : this.intervalDays,
      repetition: data.repetition.present
          ? data.repetition.value
          : this.repetition,
      lapseCount: data.lapseCount.present
          ? data.lapseCount.value
          : this.lapseCount,
      consecutiveFailures: data.consecutiveFailures.present
          ? data.consecutiveFailures.value
          : this.consecutiveFailures,
      isLeech: data.isLeech.present ? data.isLeech.value : this.isLeech,
      lastReviewedAtMs: data.lastReviewedAtMs.present
          ? data.lastReviewedAtMs.value
          : this.lastReviewedAtMs,
      nextReviewAtMs: data.nextReviewAtMs.present
          ? data.nextReviewAtMs.value
          : this.nextReviewAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalVocabItem(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('word: $word, ')
          ..write('translation: $translation, ')
          ..write('contextSentence: $contextSentence, ')
          ..write('stability: $stability, ')
          ..write('difficultyFsrs: $difficultyFsrs, ')
          ..write('easinessFactor: $easinessFactor, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('repetition: $repetition, ')
          ..write('lapseCount: $lapseCount, ')
          ..write('consecutiveFailures: $consecutiveFailures, ')
          ..write('isLeech: $isLeech, ')
          ..write('lastReviewedAtMs: $lastReviewedAtMs, ')
          ..write('nextReviewAtMs: $nextReviewAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('syncStatus: $syncStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    word,
    translation,
    contextSentence,
    stability,
    difficultyFsrs,
    easinessFactor,
    intervalDays,
    repetition,
    lapseCount,
    consecutiveFailures,
    isLeech,
    lastReviewedAtMs,
    nextReviewAtMs,
    updatedAtMs,
    syncStatus,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalVocabItem &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.word == this.word &&
          other.translation == this.translation &&
          other.contextSentence == this.contextSentence &&
          other.stability == this.stability &&
          other.difficultyFsrs == this.difficultyFsrs &&
          other.easinessFactor == this.easinessFactor &&
          other.intervalDays == this.intervalDays &&
          other.repetition == this.repetition &&
          other.lapseCount == this.lapseCount &&
          other.consecutiveFailures == this.consecutiveFailures &&
          other.isLeech == this.isLeech &&
          other.lastReviewedAtMs == this.lastReviewedAtMs &&
          other.nextReviewAtMs == this.nextReviewAtMs &&
          other.updatedAtMs == this.updatedAtMs &&
          other.syncStatus == this.syncStatus);
}

class LocalVocabItemsCompanion extends UpdateCompanion<LocalVocabItem> {
  final Value<String?> id;
  final Value<String> userId;
  final Value<String> word;
  final Value<String> translation;
  final Value<String?> contextSentence;
  final Value<double> stability;
  final Value<double> difficultyFsrs;
  final Value<double> easinessFactor;
  final Value<int> intervalDays;
  final Value<int> repetition;
  final Value<int> lapseCount;
  final Value<int> consecutiveFailures;
  final Value<int> isLeech;
  final Value<int?> lastReviewedAtMs;
  final Value<int> nextReviewAtMs;
  final Value<int> updatedAtMs;
  final Value<String> syncStatus;
  final Value<int> rowid;
  const LocalVocabItemsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.word = const Value.absent(),
    this.translation = const Value.absent(),
    this.contextSentence = const Value.absent(),
    this.stability = const Value.absent(),
    this.difficultyFsrs = const Value.absent(),
    this.easinessFactor = const Value.absent(),
    this.intervalDays = const Value.absent(),
    this.repetition = const Value.absent(),
    this.lapseCount = const Value.absent(),
    this.consecutiveFailures = const Value.absent(),
    this.isLeech = const Value.absent(),
    this.lastReviewedAtMs = const Value.absent(),
    this.nextReviewAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalVocabItemsCompanion.insert({
    this.id = const Value.absent(),
    required String userId,
    required String word,
    required String translation,
    this.contextSentence = const Value.absent(),
    this.stability = const Value.absent(),
    this.difficultyFsrs = const Value.absent(),
    this.easinessFactor = const Value.absent(),
    this.intervalDays = const Value.absent(),
    this.repetition = const Value.absent(),
    this.lapseCount = const Value.absent(),
    this.consecutiveFailures = const Value.absent(),
    this.isLeech = const Value.absent(),
    this.lastReviewedAtMs = const Value.absent(),
    required int nextReviewAtMs,
    required int updatedAtMs,
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       word = Value(word),
       translation = Value(translation),
       nextReviewAtMs = Value(nextReviewAtMs),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<LocalVocabItem> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? word,
    Expression<String>? translation,
    Expression<String>? contextSentence,
    Expression<double>? stability,
    Expression<double>? difficultyFsrs,
    Expression<double>? easinessFactor,
    Expression<int>? intervalDays,
    Expression<int>? repetition,
    Expression<int>? lapseCount,
    Expression<int>? consecutiveFailures,
    Expression<int>? isLeech,
    Expression<int>? lastReviewedAtMs,
    Expression<int>? nextReviewAtMs,
    Expression<int>? updatedAtMs,
    Expression<String>? syncStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (word != null) 'word': word,
      if (translation != null) 'translation': translation,
      if (contextSentence != null) 'context_sentence': contextSentence,
      if (stability != null) 'stability': stability,
      if (difficultyFsrs != null) 'difficulty_fsrs': difficultyFsrs,
      if (easinessFactor != null) 'easiness_factor': easinessFactor,
      if (intervalDays != null) 'interval_days': intervalDays,
      if (repetition != null) 'repetition': repetition,
      if (lapseCount != null) 'lapse_count': lapseCount,
      if (consecutiveFailures != null)
        'consecutive_failures': consecutiveFailures,
      if (isLeech != null) 'is_leech': isLeech,
      if (lastReviewedAtMs != null) 'last_reviewed_at_ms': lastReviewedAtMs,
      if (nextReviewAtMs != null) 'next_review_at_ms': nextReviewAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalVocabItemsCompanion copyWith({
    Value<String?>? id,
    Value<String>? userId,
    Value<String>? word,
    Value<String>? translation,
    Value<String?>? contextSentence,
    Value<double>? stability,
    Value<double>? difficultyFsrs,
    Value<double>? easinessFactor,
    Value<int>? intervalDays,
    Value<int>? repetition,
    Value<int>? lapseCount,
    Value<int>? consecutiveFailures,
    Value<int>? isLeech,
    Value<int?>? lastReviewedAtMs,
    Value<int>? nextReviewAtMs,
    Value<int>? updatedAtMs,
    Value<String>? syncStatus,
    Value<int>? rowid,
  }) {
    return LocalVocabItemsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      word: word ?? this.word,
      translation: translation ?? this.translation,
      contextSentence: contextSentence ?? this.contextSentence,
      stability: stability ?? this.stability,
      difficultyFsrs: difficultyFsrs ?? this.difficultyFsrs,
      easinessFactor: easinessFactor ?? this.easinessFactor,
      intervalDays: intervalDays ?? this.intervalDays,
      repetition: repetition ?? this.repetition,
      lapseCount: lapseCount ?? this.lapseCount,
      consecutiveFailures: consecutiveFailures ?? this.consecutiveFailures,
      isLeech: isLeech ?? this.isLeech,
      lastReviewedAtMs: lastReviewedAtMs ?? this.lastReviewedAtMs,
      nextReviewAtMs: nextReviewAtMs ?? this.nextReviewAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      syncStatus: syncStatus ?? this.syncStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (word.present) {
      map['word'] = Variable<String>(word.value);
    }
    if (translation.present) {
      map['translation'] = Variable<String>(translation.value);
    }
    if (contextSentence.present) {
      map['context_sentence'] = Variable<String>(contextSentence.value);
    }
    if (stability.present) {
      map['stability'] = Variable<double>(stability.value);
    }
    if (difficultyFsrs.present) {
      map['difficulty_fsrs'] = Variable<double>(difficultyFsrs.value);
    }
    if (easinessFactor.present) {
      map['easiness_factor'] = Variable<double>(easinessFactor.value);
    }
    if (intervalDays.present) {
      map['interval_days'] = Variable<int>(intervalDays.value);
    }
    if (repetition.present) {
      map['repetition'] = Variable<int>(repetition.value);
    }
    if (lapseCount.present) {
      map['lapse_count'] = Variable<int>(lapseCount.value);
    }
    if (consecutiveFailures.present) {
      map['consecutive_failures'] = Variable<int>(consecutiveFailures.value);
    }
    if (isLeech.present) {
      map['is_leech'] = Variable<int>(isLeech.value);
    }
    if (lastReviewedAtMs.present) {
      map['last_reviewed_at_ms'] = Variable<int>(lastReviewedAtMs.value);
    }
    if (nextReviewAtMs.present) {
      map['next_review_at_ms'] = Variable<int>(nextReviewAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalVocabItemsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('word: $word, ')
          ..write('translation: $translation, ')
          ..write('contextSentence: $contextSentence, ')
          ..write('stability: $stability, ')
          ..write('difficultyFsrs: $difficultyFsrs, ')
          ..write('easinessFactor: $easinessFactor, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('repetition: $repetition, ')
          ..write('lapseCount: $lapseCount, ')
          ..write('consecutiveFailures: $consecutiveFailures, ')
          ..write('isLeech: $isLeech, ')
          ..write('lastReviewedAtMs: $lastReviewedAtMs, ')
          ..write('nextReviewAtMs: $nextReviewAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class CachedKnowledgeNodes extends Table
    with TableInfo<CachedKnowledgeNodes, CachedKnowledgeNode> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  CachedKnowledgeNodes(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY',
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _cefrLevelMeta = const VerificationMeta(
    'cefrLevel',
  );
  late final GeneratedColumn<String> cefrLevel = GeneratedColumn<String>(
    'cefr_level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (cefr_level IN (\'A1\', \'A2\', \'B1\', \'B2\', \'C1\', \'C2\'))',
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    code,
    title,
    cefrLevel,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_knowledge_nodes';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedKnowledgeNode> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('cefr_level')) {
      context.handle(
        _cefrLevelMeta,
        cefrLevel.isAcceptableOrUnknown(data['cefr_level']!, _cefrLevelMeta),
      );
    } else if (isInserting) {
      context.missing(_cefrLevelMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedKnowledgeNode map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedKnowledgeNode(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      ),
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      cefrLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cefr_level'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  CachedKnowledgeNodes createAlias(String alias) {
    return CachedKnowledgeNodes(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class CachedKnowledgeNode extends DataClass
    implements Insertable<CachedKnowledgeNode> {
  final String? id;
  final String code;
  final String title;
  final String cefrLevel;
  final int updatedAtMs;
  const CachedKnowledgeNode({
    this.id,
    required this.code,
    required this.title,
    required this.cefrLevel,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (!nullToAbsent || id != null) {
      map['id'] = Variable<String>(id);
    }
    map['code'] = Variable<String>(code);
    map['title'] = Variable<String>(title);
    map['cefr_level'] = Variable<String>(cefrLevel);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  CachedKnowledgeNodesCompanion toCompanion(bool nullToAbsent) {
    return CachedKnowledgeNodesCompanion(
      id: id == null && nullToAbsent ? const Value.absent() : Value(id),
      code: Value(code),
      title: Value(title),
      cefrLevel: Value(cefrLevel),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory CachedKnowledgeNode.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedKnowledgeNode(
      id: serializer.fromJson<String?>(json['id']),
      code: serializer.fromJson<String>(json['code']),
      title: serializer.fromJson<String>(json['title']),
      cefrLevel: serializer.fromJson<String>(json['cefr_level']),
      updatedAtMs: serializer.fromJson<int>(json['updated_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String?>(id),
      'code': serializer.toJson<String>(code),
      'title': serializer.toJson<String>(title),
      'cefr_level': serializer.toJson<String>(cefrLevel),
      'updated_at_ms': serializer.toJson<int>(updatedAtMs),
    };
  }

  CachedKnowledgeNode copyWith({
    Value<String?> id = const Value.absent(),
    String? code,
    String? title,
    String? cefrLevel,
    int? updatedAtMs,
  }) => CachedKnowledgeNode(
    id: id.present ? id.value : this.id,
    code: code ?? this.code,
    title: title ?? this.title,
    cefrLevel: cefrLevel ?? this.cefrLevel,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  CachedKnowledgeNode copyWithCompanion(CachedKnowledgeNodesCompanion data) {
    return CachedKnowledgeNode(
      id: data.id.present ? data.id.value : this.id,
      code: data.code.present ? data.code.value : this.code,
      title: data.title.present ? data.title.value : this.title,
      cefrLevel: data.cefrLevel.present ? data.cefrLevel.value : this.cefrLevel,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedKnowledgeNode(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('title: $title, ')
          ..write('cefrLevel: $cefrLevel, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, code, title, cefrLevel, updatedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedKnowledgeNode &&
          other.id == this.id &&
          other.code == this.code &&
          other.title == this.title &&
          other.cefrLevel == this.cefrLevel &&
          other.updatedAtMs == this.updatedAtMs);
}

class CachedKnowledgeNodesCompanion
    extends UpdateCompanion<CachedKnowledgeNode> {
  final Value<String?> id;
  final Value<String> code;
  final Value<String> title;
  final Value<String> cefrLevel;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const CachedKnowledgeNodesCompanion({
    this.id = const Value.absent(),
    this.code = const Value.absent(),
    this.title = const Value.absent(),
    this.cefrLevel = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedKnowledgeNodesCompanion.insert({
    this.id = const Value.absent(),
    required String code,
    required String title,
    required String cefrLevel,
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  }) : code = Value(code),
       title = Value(title),
       cefrLevel = Value(cefrLevel),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<CachedKnowledgeNode> custom({
    Expression<String>? id,
    Expression<String>? code,
    Expression<String>? title,
    Expression<String>? cefrLevel,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (code != null) 'code': code,
      if (title != null) 'title': title,
      if (cefrLevel != null) 'cefr_level': cefrLevel,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedKnowledgeNodesCompanion copyWith({
    Value<String?>? id,
    Value<String>? code,
    Value<String>? title,
    Value<String>? cefrLevel,
    Value<int>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return CachedKnowledgeNodesCompanion(
      id: id ?? this.id,
      code: code ?? this.code,
      title: title ?? this.title,
      cefrLevel: cefrLevel ?? this.cefrLevel,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (cefrLevel.present) {
      map['cefr_level'] = Variable<String>(cefrLevel.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedKnowledgeNodesCompanion(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('title: $title, ')
          ..write('cefrLevel: $cefrLevel, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class CachedKnowledgePrerequisites extends Table
    with TableInfo<CachedKnowledgePrerequisites, CachedKnowledgePrerequisite> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  CachedKnowledgePrerequisites(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _nodeIdMeta = const VerificationMeta('nodeId');
  late final GeneratedColumn<String> nodeId = GeneratedColumn<String>(
    'node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES cached_knowledge_nodes(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _prerequisiteIdMeta = const VerificationMeta(
    'prerequisiteId',
  );
  late final GeneratedColumn<String> prerequisiteId = GeneratedColumn<String>(
    'prerequisite_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES cached_knowledge_nodes(id) ON DELETE CASCADE',
  );
  @override
  List<GeneratedColumn> get $columns => [nodeId, prerequisiteId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_knowledge_prerequisites';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedKnowledgePrerequisite> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('node_id')) {
      context.handle(
        _nodeIdMeta,
        nodeId.isAcceptableOrUnknown(data['node_id']!, _nodeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nodeIdMeta);
    }
    if (data.containsKey('prerequisite_id')) {
      context.handle(
        _prerequisiteIdMeta,
        prerequisiteId.isAcceptableOrUnknown(
          data['prerequisite_id']!,
          _prerequisiteIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_prerequisiteIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {nodeId, prerequisiteId};
  @override
  CachedKnowledgePrerequisite map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedKnowledgePrerequisite(
      nodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}node_id'],
      )!,
      prerequisiteId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prerequisite_id'],
      )!,
    );
  }

  @override
  CachedKnowledgePrerequisites createAlias(String alias) {
    return CachedKnowledgePrerequisites(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY (node_id, prerequisite_id)',
    'CHECK (node_id <> prerequisite_id)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class CachedKnowledgePrerequisite extends DataClass
    implements Insertable<CachedKnowledgePrerequisite> {
  final String nodeId;
  final String prerequisiteId;
  const CachedKnowledgePrerequisite({
    required this.nodeId,
    required this.prerequisiteId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['node_id'] = Variable<String>(nodeId);
    map['prerequisite_id'] = Variable<String>(prerequisiteId);
    return map;
  }

  CachedKnowledgePrerequisitesCompanion toCompanion(bool nullToAbsent) {
    return CachedKnowledgePrerequisitesCompanion(
      nodeId: Value(nodeId),
      prerequisiteId: Value(prerequisiteId),
    );
  }

  factory CachedKnowledgePrerequisite.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedKnowledgePrerequisite(
      nodeId: serializer.fromJson<String>(json['node_id']),
      prerequisiteId: serializer.fromJson<String>(json['prerequisite_id']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'node_id': serializer.toJson<String>(nodeId),
      'prerequisite_id': serializer.toJson<String>(prerequisiteId),
    };
  }

  CachedKnowledgePrerequisite copyWith({
    String? nodeId,
    String? prerequisiteId,
  }) => CachedKnowledgePrerequisite(
    nodeId: nodeId ?? this.nodeId,
    prerequisiteId: prerequisiteId ?? this.prerequisiteId,
  );
  CachedKnowledgePrerequisite copyWithCompanion(
    CachedKnowledgePrerequisitesCompanion data,
  ) {
    return CachedKnowledgePrerequisite(
      nodeId: data.nodeId.present ? data.nodeId.value : this.nodeId,
      prerequisiteId: data.prerequisiteId.present
          ? data.prerequisiteId.value
          : this.prerequisiteId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedKnowledgePrerequisite(')
          ..write('nodeId: $nodeId, ')
          ..write('prerequisiteId: $prerequisiteId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(nodeId, prerequisiteId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedKnowledgePrerequisite &&
          other.nodeId == this.nodeId &&
          other.prerequisiteId == this.prerequisiteId);
}

class CachedKnowledgePrerequisitesCompanion
    extends UpdateCompanion<CachedKnowledgePrerequisite> {
  final Value<String> nodeId;
  final Value<String> prerequisiteId;
  final Value<int> rowid;
  const CachedKnowledgePrerequisitesCompanion({
    this.nodeId = const Value.absent(),
    this.prerequisiteId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedKnowledgePrerequisitesCompanion.insert({
    required String nodeId,
    required String prerequisiteId,
    this.rowid = const Value.absent(),
  }) : nodeId = Value(nodeId),
       prerequisiteId = Value(prerequisiteId);
  static Insertable<CachedKnowledgePrerequisite> custom({
    Expression<String>? nodeId,
    Expression<String>? prerequisiteId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (nodeId != null) 'node_id': nodeId,
      if (prerequisiteId != null) 'prerequisite_id': prerequisiteId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedKnowledgePrerequisitesCompanion copyWith({
    Value<String>? nodeId,
    Value<String>? prerequisiteId,
    Value<int>? rowid,
  }) {
    return CachedKnowledgePrerequisitesCompanion(
      nodeId: nodeId ?? this.nodeId,
      prerequisiteId: prerequisiteId ?? this.prerequisiteId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (nodeId.present) {
      map['node_id'] = Variable<String>(nodeId.value);
    }
    if (prerequisiteId.present) {
      map['prerequisite_id'] = Variable<String>(prerequisiteId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedKnowledgePrerequisitesCompanion(')
          ..write('nodeId: $nodeId, ')
          ..write('prerequisiteId: $prerequisiteId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalKnowledgeMastery extends Table
    with TableInfo<LocalKnowledgeMastery, LocalKnowledgeMasteryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalKnowledgeMastery(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE',
  );
  static const VerificationMeta _nodeIdMeta = const VerificationMeta('nodeId');
  late final GeneratedColumn<String> nodeId = GeneratedColumn<String>(
    'node_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES cached_knowledge_nodes(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _masteryMeta = const VerificationMeta(
    'mastery',
  );
  late final GeneratedColumn<double> mastery = GeneratedColumn<double>(
    'mastery',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints:
        'NOT NULL DEFAULT 0.0 CHECK (mastery BETWEEN 0.0 AND 1.0)',
    defaultValue: const CustomExpression('0.0'),
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'synced\' CHECK (sync_status IN (\'pending\', \'synced\', \'failed\'))',
    defaultValue: const CustomExpression('\'synced\''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    userId,
    nodeId,
    mastery,
    updatedAtMs,
    syncStatus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_knowledge_mastery';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalKnowledgeMasteryData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('node_id')) {
      context.handle(
        _nodeIdMeta,
        nodeId.isAcceptableOrUnknown(data['node_id']!, _nodeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_nodeIdMeta);
    }
    if (data.containsKey('mastery')) {
      context.handle(
        _masteryMeta,
        mastery.isAcceptableOrUnknown(data['mastery']!, _masteryMeta),
      );
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId, nodeId};
  @override
  LocalKnowledgeMasteryData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalKnowledgeMasteryData(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      nodeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}node_id'],
      )!,
      mastery: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}mastery'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
    );
  }

  @override
  LocalKnowledgeMastery createAlias(String alias) {
    return LocalKnowledgeMastery(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY (user_id, node_id)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class LocalKnowledgeMasteryData extends DataClass
    implements Insertable<LocalKnowledgeMasteryData> {
  final String userId;
  final String nodeId;
  final double mastery;
  final int updatedAtMs;
  final String syncStatus;
  const LocalKnowledgeMasteryData({
    required this.userId,
    required this.nodeId,
    required this.mastery,
    required this.updatedAtMs,
    required this.syncStatus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<String>(userId);
    map['node_id'] = Variable<String>(nodeId);
    map['mastery'] = Variable<double>(mastery);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    map['sync_status'] = Variable<String>(syncStatus);
    return map;
  }

  LocalKnowledgeMasteryCompanion toCompanion(bool nullToAbsent) {
    return LocalKnowledgeMasteryCompanion(
      userId: Value(userId),
      nodeId: Value(nodeId),
      mastery: Value(mastery),
      updatedAtMs: Value(updatedAtMs),
      syncStatus: Value(syncStatus),
    );
  }

  factory LocalKnowledgeMasteryData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalKnowledgeMasteryData(
      userId: serializer.fromJson<String>(json['user_id']),
      nodeId: serializer.fromJson<String>(json['node_id']),
      mastery: serializer.fromJson<double>(json['mastery']),
      updatedAtMs: serializer.fromJson<int>(json['updated_at_ms']),
      syncStatus: serializer.fromJson<String>(json['sync_status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'user_id': serializer.toJson<String>(userId),
      'node_id': serializer.toJson<String>(nodeId),
      'mastery': serializer.toJson<double>(mastery),
      'updated_at_ms': serializer.toJson<int>(updatedAtMs),
      'sync_status': serializer.toJson<String>(syncStatus),
    };
  }

  LocalKnowledgeMasteryData copyWith({
    String? userId,
    String? nodeId,
    double? mastery,
    int? updatedAtMs,
    String? syncStatus,
  }) => LocalKnowledgeMasteryData(
    userId: userId ?? this.userId,
    nodeId: nodeId ?? this.nodeId,
    mastery: mastery ?? this.mastery,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    syncStatus: syncStatus ?? this.syncStatus,
  );
  LocalKnowledgeMasteryData copyWithCompanion(
    LocalKnowledgeMasteryCompanion data,
  ) {
    return LocalKnowledgeMasteryData(
      userId: data.userId.present ? data.userId.value : this.userId,
      nodeId: data.nodeId.present ? data.nodeId.value : this.nodeId,
      mastery: data.mastery.present ? data.mastery.value : this.mastery,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalKnowledgeMasteryData(')
          ..write('userId: $userId, ')
          ..write('nodeId: $nodeId, ')
          ..write('mastery: $mastery, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('syncStatus: $syncStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(userId, nodeId, mastery, updatedAtMs, syncStatus);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalKnowledgeMasteryData &&
          other.userId == this.userId &&
          other.nodeId == this.nodeId &&
          other.mastery == this.mastery &&
          other.updatedAtMs == this.updatedAtMs &&
          other.syncStatus == this.syncStatus);
}

class LocalKnowledgeMasteryCompanion
    extends UpdateCompanion<LocalKnowledgeMasteryData> {
  final Value<String> userId;
  final Value<String> nodeId;
  final Value<double> mastery;
  final Value<int> updatedAtMs;
  final Value<String> syncStatus;
  final Value<int> rowid;
  const LocalKnowledgeMasteryCompanion({
    this.userId = const Value.absent(),
    this.nodeId = const Value.absent(),
    this.mastery = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalKnowledgeMasteryCompanion.insert({
    required String userId,
    required String nodeId,
    this.mastery = const Value.absent(),
    required int updatedAtMs,
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       nodeId = Value(nodeId),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<LocalKnowledgeMasteryData> custom({
    Expression<String>? userId,
    Expression<String>? nodeId,
    Expression<double>? mastery,
    Expression<int>? updatedAtMs,
    Expression<String>? syncStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (nodeId != null) 'node_id': nodeId,
      if (mastery != null) 'mastery': mastery,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalKnowledgeMasteryCompanion copyWith({
    Value<String>? userId,
    Value<String>? nodeId,
    Value<double>? mastery,
    Value<int>? updatedAtMs,
    Value<String>? syncStatus,
    Value<int>? rowid,
  }) {
    return LocalKnowledgeMasteryCompanion(
      userId: userId ?? this.userId,
      nodeId: nodeId ?? this.nodeId,
      mastery: mastery ?? this.mastery,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      syncStatus: syncStatus ?? this.syncStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (nodeId.present) {
      map['node_id'] = Variable<String>(nodeId.value);
    }
    if (mastery.present) {
      map['mastery'] = Variable<double>(mastery.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalKnowledgeMasteryCompanion(')
          ..write('userId: $userId, ')
          ..write('nodeId: $nodeId, ')
          ..write('mastery: $mastery, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class CachedExercises extends Table
    with TableInfo<CachedExercises, CachedExercise> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  CachedExercises(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY',
  );
  static const VerificationMeta _exerciseTypeMeta = const VerificationMeta(
    'exerciseType',
  );
  late final GeneratedColumn<String> exerciseType = GeneratedColumn<String>(
    'exercise_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (exercise_type IN (\'matching_pairs\', \'multiple_choice\', \'word_order\', \'fill_blank\', \'listening\', \'translation\', \'speaking\'))',
  );
  static const VerificationMeta _topicMeta = const VerificationMeta('topic');
  late final GeneratedColumn<String> topic = GeneratedColumn<String>(
    'topic',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _questionMeta = const VerificationMeta(
    'question',
  );
  late final GeneratedColumn<String> question = GeneratedColumn<String>(
    'question',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _correctAnswerMeta = const VerificationMeta(
    'correctAnswer',
  );
  late final GeneratedColumn<String> correctAnswer = GeneratedColumn<String>(
    'correct_answer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  static const VerificationMeta _acceptableAnswersJsonMeta =
      const VerificationMeta('acceptableAnswersJson');
  late final GeneratedColumn<String> acceptableAnswersJson =
      GeneratedColumn<String>(
        'acceptable_answers_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: 'NOT NULL DEFAULT \'[]\'',
        defaultValue: const CustomExpression('\'[]\''),
      );
  static const VerificationMeta _distractorsJsonMeta = const VerificationMeta(
    'distractorsJson',
  );
  late final GeneratedColumn<String> distractorsJson = GeneratedColumn<String>(
    'distractors_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'[]\'',
    defaultValue: const CustomExpression('\'[]\''),
  );
  static const VerificationMeta _optionsJsonMeta = const VerificationMeta(
    'optionsJson',
  );
  late final GeneratedColumn<String> optionsJson = GeneratedColumn<String>(
    'options_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'[]\'',
    defaultValue: const CustomExpression('\'[]\''),
  );
  static const VerificationMeta _matchingPairsJsonMeta = const VerificationMeta(
    'matchingPairsJson',
  );
  late final GeneratedColumn<String> matchingPairsJson =
      GeneratedColumn<String>(
        'matching_pairs_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: '',
      );
  static const VerificationMeta _audioTextMeta = const VerificationMeta(
    'audioText',
  );
  late final GeneratedColumn<String> audioText = GeneratedColumn<String>(
    'audio_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _explanationMeta = const VerificationMeta(
    'explanation',
  );
  late final GeneratedColumn<String> explanation = GeneratedColumn<String>(
    'explanation',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _selectionModeMeta = const VerificationMeta(
    'selectionMode',
  );
  late final GeneratedColumn<String> selectionMode = GeneratedColumn<String>(
    'selection_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'single\' CHECK (selection_mode IN (\'single\', \'multiple\'))',
    defaultValue: const CustomExpression('\'single\''),
  );
  static const VerificationMeta _difficultyEloMeta = const VerificationMeta(
    'difficultyElo',
  );
  late final GeneratedColumn<int> difficultyElo = GeneratedColumn<int>(
    'difficulty_elo',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000)',
  );
  static const VerificationMeta _cefrLevelMeta = const VerificationMeta(
    'cefrLevel',
  );
  late final GeneratedColumn<String> cefrLevel = GeneratedColumn<String>(
    'cefr_level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (cefr_level IN (\'A1\', \'A2\', \'B1\', \'B2\', \'C1\', \'C2\'))',
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    exerciseType,
    topic,
    question,
    correctAnswer,
    acceptableAnswersJson,
    distractorsJson,
    optionsJson,
    matchingPairsJson,
    audioText,
    explanation,
    selectionMode,
    difficultyElo,
    cefrLevel,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_exercises';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedExercise> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('exercise_type')) {
      context.handle(
        _exerciseTypeMeta,
        exerciseType.isAcceptableOrUnknown(
          data['exercise_type']!,
          _exerciseTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_exerciseTypeMeta);
    }
    if (data.containsKey('topic')) {
      context.handle(
        _topicMeta,
        topic.isAcceptableOrUnknown(data['topic']!, _topicMeta),
      );
    } else if (isInserting) {
      context.missing(_topicMeta);
    }
    if (data.containsKey('question')) {
      context.handle(
        _questionMeta,
        question.isAcceptableOrUnknown(data['question']!, _questionMeta),
      );
    } else if (isInserting) {
      context.missing(_questionMeta);
    }
    if (data.containsKey('correct_answer')) {
      context.handle(
        _correctAnswerMeta,
        correctAnswer.isAcceptableOrUnknown(
          data['correct_answer']!,
          _correctAnswerMeta,
        ),
      );
    }
    if (data.containsKey('acceptable_answers_json')) {
      context.handle(
        _acceptableAnswersJsonMeta,
        acceptableAnswersJson.isAcceptableOrUnknown(
          data['acceptable_answers_json']!,
          _acceptableAnswersJsonMeta,
        ),
      );
    }
    if (data.containsKey('distractors_json')) {
      context.handle(
        _distractorsJsonMeta,
        distractorsJson.isAcceptableOrUnknown(
          data['distractors_json']!,
          _distractorsJsonMeta,
        ),
      );
    }
    if (data.containsKey('options_json')) {
      context.handle(
        _optionsJsonMeta,
        optionsJson.isAcceptableOrUnknown(
          data['options_json']!,
          _optionsJsonMeta,
        ),
      );
    }
    if (data.containsKey('matching_pairs_json')) {
      context.handle(
        _matchingPairsJsonMeta,
        matchingPairsJson.isAcceptableOrUnknown(
          data['matching_pairs_json']!,
          _matchingPairsJsonMeta,
        ),
      );
    }
    if (data.containsKey('audio_text')) {
      context.handle(
        _audioTextMeta,
        audioText.isAcceptableOrUnknown(data['audio_text']!, _audioTextMeta),
      );
    }
    if (data.containsKey('explanation')) {
      context.handle(
        _explanationMeta,
        explanation.isAcceptableOrUnknown(
          data['explanation']!,
          _explanationMeta,
        ),
      );
    }
    if (data.containsKey('selection_mode')) {
      context.handle(
        _selectionModeMeta,
        selectionMode.isAcceptableOrUnknown(
          data['selection_mode']!,
          _selectionModeMeta,
        ),
      );
    }
    if (data.containsKey('difficulty_elo')) {
      context.handle(
        _difficultyEloMeta,
        difficultyElo.isAcceptableOrUnknown(
          data['difficulty_elo']!,
          _difficultyEloMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_difficultyEloMeta);
    }
    if (data.containsKey('cefr_level')) {
      context.handle(
        _cefrLevelMeta,
        cefrLevel.isAcceptableOrUnknown(data['cefr_level']!, _cefrLevelMeta),
      );
    } else if (isInserting) {
      context.missing(_cefrLevelMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedExercise map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedExercise(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      ),
      exerciseType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exercise_type'],
      )!,
      topic: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}topic'],
      )!,
      question: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}question'],
      )!,
      correctAnswer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}correct_answer'],
      )!,
      acceptableAnswersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}acceptable_answers_json'],
      )!,
      distractorsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}distractors_json'],
      )!,
      optionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}options_json'],
      )!,
      matchingPairsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}matching_pairs_json'],
      ),
      audioText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audio_text'],
      ),
      explanation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}explanation'],
      ),
      selectionMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}selection_mode'],
      )!,
      difficultyElo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}difficulty_elo'],
      )!,
      cefrLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cefr_level'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  CachedExercises createAlias(String alias) {
    return CachedExercises(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class CachedExercise extends DataClass implements Insertable<CachedExercise> {
  final String? id;
  final String exerciseType;
  final String topic;
  final String question;
  final String correctAnswer;
  final String acceptableAnswersJson;
  final String distractorsJson;
  final String optionsJson;
  final String? matchingPairsJson;
  final String? audioText;
  final String? explanation;
  final String selectionMode;
  final int difficultyElo;
  final String cefrLevel;
  final int updatedAtMs;
  const CachedExercise({
    this.id,
    required this.exerciseType,
    required this.topic,
    required this.question,
    required this.correctAnswer,
    required this.acceptableAnswersJson,
    required this.distractorsJson,
    required this.optionsJson,
    this.matchingPairsJson,
    this.audioText,
    this.explanation,
    required this.selectionMode,
    required this.difficultyElo,
    required this.cefrLevel,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (!nullToAbsent || id != null) {
      map['id'] = Variable<String>(id);
    }
    map['exercise_type'] = Variable<String>(exerciseType);
    map['topic'] = Variable<String>(topic);
    map['question'] = Variable<String>(question);
    map['correct_answer'] = Variable<String>(correctAnswer);
    map['acceptable_answers_json'] = Variable<String>(acceptableAnswersJson);
    map['distractors_json'] = Variable<String>(distractorsJson);
    map['options_json'] = Variable<String>(optionsJson);
    if (!nullToAbsent || matchingPairsJson != null) {
      map['matching_pairs_json'] = Variable<String>(matchingPairsJson);
    }
    if (!nullToAbsent || audioText != null) {
      map['audio_text'] = Variable<String>(audioText);
    }
    if (!nullToAbsent || explanation != null) {
      map['explanation'] = Variable<String>(explanation);
    }
    map['selection_mode'] = Variable<String>(selectionMode);
    map['difficulty_elo'] = Variable<int>(difficultyElo);
    map['cefr_level'] = Variable<String>(cefrLevel);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  CachedExercisesCompanion toCompanion(bool nullToAbsent) {
    return CachedExercisesCompanion(
      id: id == null && nullToAbsent ? const Value.absent() : Value(id),
      exerciseType: Value(exerciseType),
      topic: Value(topic),
      question: Value(question),
      correctAnswer: Value(correctAnswer),
      acceptableAnswersJson: Value(acceptableAnswersJson),
      distractorsJson: Value(distractorsJson),
      optionsJson: Value(optionsJson),
      matchingPairsJson: matchingPairsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(matchingPairsJson),
      audioText: audioText == null && nullToAbsent
          ? const Value.absent()
          : Value(audioText),
      explanation: explanation == null && nullToAbsent
          ? const Value.absent()
          : Value(explanation),
      selectionMode: Value(selectionMode),
      difficultyElo: Value(difficultyElo),
      cefrLevel: Value(cefrLevel),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory CachedExercise.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedExercise(
      id: serializer.fromJson<String?>(json['id']),
      exerciseType: serializer.fromJson<String>(json['exercise_type']),
      topic: serializer.fromJson<String>(json['topic']),
      question: serializer.fromJson<String>(json['question']),
      correctAnswer: serializer.fromJson<String>(json['correct_answer']),
      acceptableAnswersJson: serializer.fromJson<String>(
        json['acceptable_answers_json'],
      ),
      distractorsJson: serializer.fromJson<String>(json['distractors_json']),
      optionsJson: serializer.fromJson<String>(json['options_json']),
      matchingPairsJson: serializer.fromJson<String?>(
        json['matching_pairs_json'],
      ),
      audioText: serializer.fromJson<String?>(json['audio_text']),
      explanation: serializer.fromJson<String?>(json['explanation']),
      selectionMode: serializer.fromJson<String>(json['selection_mode']),
      difficultyElo: serializer.fromJson<int>(json['difficulty_elo']),
      cefrLevel: serializer.fromJson<String>(json['cefr_level']),
      updatedAtMs: serializer.fromJson<int>(json['updated_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String?>(id),
      'exercise_type': serializer.toJson<String>(exerciseType),
      'topic': serializer.toJson<String>(topic),
      'question': serializer.toJson<String>(question),
      'correct_answer': serializer.toJson<String>(correctAnswer),
      'acceptable_answers_json': serializer.toJson<String>(
        acceptableAnswersJson,
      ),
      'distractors_json': serializer.toJson<String>(distractorsJson),
      'options_json': serializer.toJson<String>(optionsJson),
      'matching_pairs_json': serializer.toJson<String?>(matchingPairsJson),
      'audio_text': serializer.toJson<String?>(audioText),
      'explanation': serializer.toJson<String?>(explanation),
      'selection_mode': serializer.toJson<String>(selectionMode),
      'difficulty_elo': serializer.toJson<int>(difficultyElo),
      'cefr_level': serializer.toJson<String>(cefrLevel),
      'updated_at_ms': serializer.toJson<int>(updatedAtMs),
    };
  }

  CachedExercise copyWith({
    Value<String?> id = const Value.absent(),
    String? exerciseType,
    String? topic,
    String? question,
    String? correctAnswer,
    String? acceptableAnswersJson,
    String? distractorsJson,
    String? optionsJson,
    Value<String?> matchingPairsJson = const Value.absent(),
    Value<String?> audioText = const Value.absent(),
    Value<String?> explanation = const Value.absent(),
    String? selectionMode,
    int? difficultyElo,
    String? cefrLevel,
    int? updatedAtMs,
  }) => CachedExercise(
    id: id.present ? id.value : this.id,
    exerciseType: exerciseType ?? this.exerciseType,
    topic: topic ?? this.topic,
    question: question ?? this.question,
    correctAnswer: correctAnswer ?? this.correctAnswer,
    acceptableAnswersJson: acceptableAnswersJson ?? this.acceptableAnswersJson,
    distractorsJson: distractorsJson ?? this.distractorsJson,
    optionsJson: optionsJson ?? this.optionsJson,
    matchingPairsJson: matchingPairsJson.present
        ? matchingPairsJson.value
        : this.matchingPairsJson,
    audioText: audioText.present ? audioText.value : this.audioText,
    explanation: explanation.present ? explanation.value : this.explanation,
    selectionMode: selectionMode ?? this.selectionMode,
    difficultyElo: difficultyElo ?? this.difficultyElo,
    cefrLevel: cefrLevel ?? this.cefrLevel,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  CachedExercise copyWithCompanion(CachedExercisesCompanion data) {
    return CachedExercise(
      id: data.id.present ? data.id.value : this.id,
      exerciseType: data.exerciseType.present
          ? data.exerciseType.value
          : this.exerciseType,
      topic: data.topic.present ? data.topic.value : this.topic,
      question: data.question.present ? data.question.value : this.question,
      correctAnswer: data.correctAnswer.present
          ? data.correctAnswer.value
          : this.correctAnswer,
      acceptableAnswersJson: data.acceptableAnswersJson.present
          ? data.acceptableAnswersJson.value
          : this.acceptableAnswersJson,
      distractorsJson: data.distractorsJson.present
          ? data.distractorsJson.value
          : this.distractorsJson,
      optionsJson: data.optionsJson.present
          ? data.optionsJson.value
          : this.optionsJson,
      matchingPairsJson: data.matchingPairsJson.present
          ? data.matchingPairsJson.value
          : this.matchingPairsJson,
      audioText: data.audioText.present ? data.audioText.value : this.audioText,
      explanation: data.explanation.present
          ? data.explanation.value
          : this.explanation,
      selectionMode: data.selectionMode.present
          ? data.selectionMode.value
          : this.selectionMode,
      difficultyElo: data.difficultyElo.present
          ? data.difficultyElo.value
          : this.difficultyElo,
      cefrLevel: data.cefrLevel.present ? data.cefrLevel.value : this.cefrLevel,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedExercise(')
          ..write('id: $id, ')
          ..write('exerciseType: $exerciseType, ')
          ..write('topic: $topic, ')
          ..write('question: $question, ')
          ..write('correctAnswer: $correctAnswer, ')
          ..write('acceptableAnswersJson: $acceptableAnswersJson, ')
          ..write('distractorsJson: $distractorsJson, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('matchingPairsJson: $matchingPairsJson, ')
          ..write('audioText: $audioText, ')
          ..write('explanation: $explanation, ')
          ..write('selectionMode: $selectionMode, ')
          ..write('difficultyElo: $difficultyElo, ')
          ..write('cefrLevel: $cefrLevel, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    exerciseType,
    topic,
    question,
    correctAnswer,
    acceptableAnswersJson,
    distractorsJson,
    optionsJson,
    matchingPairsJson,
    audioText,
    explanation,
    selectionMode,
    difficultyElo,
    cefrLevel,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedExercise &&
          other.id == this.id &&
          other.exerciseType == this.exerciseType &&
          other.topic == this.topic &&
          other.question == this.question &&
          other.correctAnswer == this.correctAnswer &&
          other.acceptableAnswersJson == this.acceptableAnswersJson &&
          other.distractorsJson == this.distractorsJson &&
          other.optionsJson == this.optionsJson &&
          other.matchingPairsJson == this.matchingPairsJson &&
          other.audioText == this.audioText &&
          other.explanation == this.explanation &&
          other.selectionMode == this.selectionMode &&
          other.difficultyElo == this.difficultyElo &&
          other.cefrLevel == this.cefrLevel &&
          other.updatedAtMs == this.updatedAtMs);
}

class CachedExercisesCompanion extends UpdateCompanion<CachedExercise> {
  final Value<String?> id;
  final Value<String> exerciseType;
  final Value<String> topic;
  final Value<String> question;
  final Value<String> correctAnswer;
  final Value<String> acceptableAnswersJson;
  final Value<String> distractorsJson;
  final Value<String> optionsJson;
  final Value<String?> matchingPairsJson;
  final Value<String?> audioText;
  final Value<String?> explanation;
  final Value<String> selectionMode;
  final Value<int> difficultyElo;
  final Value<String> cefrLevel;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const CachedExercisesCompanion({
    this.id = const Value.absent(),
    this.exerciseType = const Value.absent(),
    this.topic = const Value.absent(),
    this.question = const Value.absent(),
    this.correctAnswer = const Value.absent(),
    this.acceptableAnswersJson = const Value.absent(),
    this.distractorsJson = const Value.absent(),
    this.optionsJson = const Value.absent(),
    this.matchingPairsJson = const Value.absent(),
    this.audioText = const Value.absent(),
    this.explanation = const Value.absent(),
    this.selectionMode = const Value.absent(),
    this.difficultyElo = const Value.absent(),
    this.cefrLevel = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedExercisesCompanion.insert({
    this.id = const Value.absent(),
    required String exerciseType,
    required String topic,
    required String question,
    this.correctAnswer = const Value.absent(),
    this.acceptableAnswersJson = const Value.absent(),
    this.distractorsJson = const Value.absent(),
    this.optionsJson = const Value.absent(),
    this.matchingPairsJson = const Value.absent(),
    this.audioText = const Value.absent(),
    this.explanation = const Value.absent(),
    this.selectionMode = const Value.absent(),
    required int difficultyElo,
    required String cefrLevel,
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  }) : exerciseType = Value(exerciseType),
       topic = Value(topic),
       question = Value(question),
       difficultyElo = Value(difficultyElo),
       cefrLevel = Value(cefrLevel),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<CachedExercise> custom({
    Expression<String>? id,
    Expression<String>? exerciseType,
    Expression<String>? topic,
    Expression<String>? question,
    Expression<String>? correctAnswer,
    Expression<String>? acceptableAnswersJson,
    Expression<String>? distractorsJson,
    Expression<String>? optionsJson,
    Expression<String>? matchingPairsJson,
    Expression<String>? audioText,
    Expression<String>? explanation,
    Expression<String>? selectionMode,
    Expression<int>? difficultyElo,
    Expression<String>? cefrLevel,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (exerciseType != null) 'exercise_type': exerciseType,
      if (topic != null) 'topic': topic,
      if (question != null) 'question': question,
      if (correctAnswer != null) 'correct_answer': correctAnswer,
      if (acceptableAnswersJson != null)
        'acceptable_answers_json': acceptableAnswersJson,
      if (distractorsJson != null) 'distractors_json': distractorsJson,
      if (optionsJson != null) 'options_json': optionsJson,
      if (matchingPairsJson != null) 'matching_pairs_json': matchingPairsJson,
      if (audioText != null) 'audio_text': audioText,
      if (explanation != null) 'explanation': explanation,
      if (selectionMode != null) 'selection_mode': selectionMode,
      if (difficultyElo != null) 'difficulty_elo': difficultyElo,
      if (cefrLevel != null) 'cefr_level': cefrLevel,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedExercisesCompanion copyWith({
    Value<String?>? id,
    Value<String>? exerciseType,
    Value<String>? topic,
    Value<String>? question,
    Value<String>? correctAnswer,
    Value<String>? acceptableAnswersJson,
    Value<String>? distractorsJson,
    Value<String>? optionsJson,
    Value<String?>? matchingPairsJson,
    Value<String?>? audioText,
    Value<String?>? explanation,
    Value<String>? selectionMode,
    Value<int>? difficultyElo,
    Value<String>? cefrLevel,
    Value<int>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return CachedExercisesCompanion(
      id: id ?? this.id,
      exerciseType: exerciseType ?? this.exerciseType,
      topic: topic ?? this.topic,
      question: question ?? this.question,
      correctAnswer: correctAnswer ?? this.correctAnswer,
      acceptableAnswersJson:
          acceptableAnswersJson ?? this.acceptableAnswersJson,
      distractorsJson: distractorsJson ?? this.distractorsJson,
      optionsJson: optionsJson ?? this.optionsJson,
      matchingPairsJson: matchingPairsJson ?? this.matchingPairsJson,
      audioText: audioText ?? this.audioText,
      explanation: explanation ?? this.explanation,
      selectionMode: selectionMode ?? this.selectionMode,
      difficultyElo: difficultyElo ?? this.difficultyElo,
      cefrLevel: cefrLevel ?? this.cefrLevel,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (exerciseType.present) {
      map['exercise_type'] = Variable<String>(exerciseType.value);
    }
    if (topic.present) {
      map['topic'] = Variable<String>(topic.value);
    }
    if (question.present) {
      map['question'] = Variable<String>(question.value);
    }
    if (correctAnswer.present) {
      map['correct_answer'] = Variable<String>(correctAnswer.value);
    }
    if (acceptableAnswersJson.present) {
      map['acceptable_answers_json'] = Variable<String>(
        acceptableAnswersJson.value,
      );
    }
    if (distractorsJson.present) {
      map['distractors_json'] = Variable<String>(distractorsJson.value);
    }
    if (optionsJson.present) {
      map['options_json'] = Variable<String>(optionsJson.value);
    }
    if (matchingPairsJson.present) {
      map['matching_pairs_json'] = Variable<String>(matchingPairsJson.value);
    }
    if (audioText.present) {
      map['audio_text'] = Variable<String>(audioText.value);
    }
    if (explanation.present) {
      map['explanation'] = Variable<String>(explanation.value);
    }
    if (selectionMode.present) {
      map['selection_mode'] = Variable<String>(selectionMode.value);
    }
    if (difficultyElo.present) {
      map['difficulty_elo'] = Variable<int>(difficultyElo.value);
    }
    if (cefrLevel.present) {
      map['cefr_level'] = Variable<String>(cefrLevel.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedExercisesCompanion(')
          ..write('id: $id, ')
          ..write('exerciseType: $exerciseType, ')
          ..write('topic: $topic, ')
          ..write('question: $question, ')
          ..write('correctAnswer: $correctAnswer, ')
          ..write('acceptableAnswersJson: $acceptableAnswersJson, ')
          ..write('distractorsJson: $distractorsJson, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('matchingPairsJson: $matchingPairsJson, ')
          ..write('audioText: $audioText, ')
          ..write('explanation: $explanation, ')
          ..write('selectionMode: $selectionMode, ')
          ..write('difficultyElo: $difficultyElo, ')
          ..write('cefrLevel: $cefrLevel, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalLessonSessions extends Table
    with TableInfo<LocalLessonSessions, LocalLessonSession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalLessonSessions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY',
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE',
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (state IN (\'loading\', \'in_progress\', \'feedback_good\', \'feedback_bad\', \'game_over\', \'completed\'))',
  );
  static const VerificationMeta _currentIndexMeta = const VerificationMeta(
    'currentIndex',
  );
  late final GeneratedColumn<int> currentIndex = GeneratedColumn<int>(
    'current_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints:
        'NOT NULL DEFAULT 0 CHECK (current_index BETWEEN 0 AND 7)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _remainingHeartsMeta = const VerificationMeta(
    'remainingHearts',
  );
  late final GeneratedColumn<int> remainingHearts = GeneratedColumn<int>(
    'remaining_hearts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints:
        'NOT NULL DEFAULT 5 CHECK (remaining_hearts BETWEEN 0 AND 5)',
    defaultValue: const CustomExpression('5'),
  );
  static const VerificationMeta _comboStreakMeta = const VerificationMeta(
    'comboStreak',
  );
  late final GeneratedColumn<int> comboStreak = GeneratedColumn<int>(
    'combo_streak',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (combo_streak >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _correctCountMeta = const VerificationMeta(
    'correctCount',
  );
  late final GeneratedColumn<int> correctCount = GeneratedColumn<int>(
    'correct_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (correct_count >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _hasUsedSilenceForgivenessMeta =
      const VerificationMeta('hasUsedSilenceForgiveness');
  late final GeneratedColumn<int> hasUsedSilenceForgiveness =
      GeneratedColumn<int>(
        'has_used_silence_forgiveness',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        $customConstraints:
            'NOT NULL DEFAULT 0 CHECK (has_used_silence_forgiveness IN (0, 1))',
        defaultValue: const CustomExpression('0'),
      );
  static const VerificationMeta _freezeExpiresAtMsMeta = const VerificationMeta(
    'freezeExpiresAtMs',
  );
  late final GeneratedColumn<int> freezeExpiresAtMs = GeneratedColumn<int>(
    'freeze_expires_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _accuracyRatioMeta = const VerificationMeta(
    'accuracyRatio',
  );
  late final GeneratedColumn<double> accuracyRatio = GeneratedColumn<double>(
    'accuracy_ratio',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints:
        'NOT NULL DEFAULT 0.0 CHECK (accuracy_ratio BETWEEN 0.0 AND 1.0)',
    defaultValue: const CustomExpression('0.0'),
  );
  static const VerificationMeta _xpEarnedMeta = const VerificationMeta(
    'xpEarned',
  );
  late final GeneratedColumn<int> xpEarned = GeneratedColumn<int>(
    'xp_earned',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (xp_earned >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _heartsLostMeta = const VerificationMeta(
    'heartsLost',
  );
  late final GeneratedColumn<int> heartsLost = GeneratedColumn<int>(
    'hearts_lost',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (hearts_lost >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _startedAtMsMeta = const VerificationMeta(
    'startedAtMs',
  );
  late final GeneratedColumn<int> startedAtMs = GeneratedColumn<int>(
    'started_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _completedAtMsMeta = const VerificationMeta(
    'completedAtMs',
  );
  late final GeneratedColumn<int> completedAtMs = GeneratedColumn<int>(
    'completed_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  late final GeneratedColumn<String> syncStatus = GeneratedColumn<String>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'synced\' CHECK (sync_status IN (\'pending\', \'synced\', \'failed\'))',
    defaultValue: const CustomExpression('\'synced\''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    state,
    currentIndex,
    remainingHearts,
    comboStreak,
    correctCount,
    hasUsedSilenceForgiveness,
    freezeExpiresAtMs,
    accuracyRatio,
    xpEarned,
    heartsLost,
    startedAtMs,
    completedAtMs,
    syncStatus,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_lesson_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalLessonSession> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('current_index')) {
      context.handle(
        _currentIndexMeta,
        currentIndex.isAcceptableOrUnknown(
          data['current_index']!,
          _currentIndexMeta,
        ),
      );
    }
    if (data.containsKey('remaining_hearts')) {
      context.handle(
        _remainingHeartsMeta,
        remainingHearts.isAcceptableOrUnknown(
          data['remaining_hearts']!,
          _remainingHeartsMeta,
        ),
      );
    }
    if (data.containsKey('combo_streak')) {
      context.handle(
        _comboStreakMeta,
        comboStreak.isAcceptableOrUnknown(
          data['combo_streak']!,
          _comboStreakMeta,
        ),
      );
    }
    if (data.containsKey('correct_count')) {
      context.handle(
        _correctCountMeta,
        correctCount.isAcceptableOrUnknown(
          data['correct_count']!,
          _correctCountMeta,
        ),
      );
    }
    if (data.containsKey('has_used_silence_forgiveness')) {
      context.handle(
        _hasUsedSilenceForgivenessMeta,
        hasUsedSilenceForgiveness.isAcceptableOrUnknown(
          data['has_used_silence_forgiveness']!,
          _hasUsedSilenceForgivenessMeta,
        ),
      );
    }
    if (data.containsKey('freeze_expires_at_ms')) {
      context.handle(
        _freezeExpiresAtMsMeta,
        freezeExpiresAtMs.isAcceptableOrUnknown(
          data['freeze_expires_at_ms']!,
          _freezeExpiresAtMsMeta,
        ),
      );
    }
    if (data.containsKey('accuracy_ratio')) {
      context.handle(
        _accuracyRatioMeta,
        accuracyRatio.isAcceptableOrUnknown(
          data['accuracy_ratio']!,
          _accuracyRatioMeta,
        ),
      );
    }
    if (data.containsKey('xp_earned')) {
      context.handle(
        _xpEarnedMeta,
        xpEarned.isAcceptableOrUnknown(data['xp_earned']!, _xpEarnedMeta),
      );
    }
    if (data.containsKey('hearts_lost')) {
      context.handle(
        _heartsLostMeta,
        heartsLost.isAcceptableOrUnknown(data['hearts_lost']!, _heartsLostMeta),
      );
    }
    if (data.containsKey('started_at_ms')) {
      context.handle(
        _startedAtMsMeta,
        startedAtMs.isAcceptableOrUnknown(
          data['started_at_ms']!,
          _startedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startedAtMsMeta);
    }
    if (data.containsKey('completed_at_ms')) {
      context.handle(
        _completedAtMsMeta,
        completedAtMs.isAcceptableOrUnknown(
          data['completed_at_ms']!,
          _completedAtMsMeta,
        ),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalLessonSession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalLessonSession(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      ),
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      currentIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_index'],
      )!,
      remainingHearts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remaining_hearts'],
      )!,
      comboStreak: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}combo_streak'],
      )!,
      correctCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}correct_count'],
      )!,
      hasUsedSilenceForgiveness: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}has_used_silence_forgiveness'],
      )!,
      freezeExpiresAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}freeze_expires_at_ms'],
      ),
      accuracyRatio: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}accuracy_ratio'],
      )!,
      xpEarned: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}xp_earned'],
      )!,
      heartsLost: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hearts_lost'],
      )!,
      startedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started_at_ms'],
      )!,
      completedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completed_at_ms'],
      ),
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_status'],
      )!,
    );
  }

  @override
  LocalLessonSessions createAlias(String alias) {
    return LocalLessonSessions(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LocalLessonSession extends DataClass
    implements Insertable<LocalLessonSession> {
  final String? id;
  final String userId;
  final String state;
  final int currentIndex;
  final int remainingHearts;
  final int comboStreak;
  final int correctCount;
  final int hasUsedSilenceForgiveness;
  final int? freezeExpiresAtMs;
  final double accuracyRatio;
  final int xpEarned;
  final int heartsLost;
  final int startedAtMs;
  final int? completedAtMs;
  final String syncStatus;
  const LocalLessonSession({
    this.id,
    required this.userId,
    required this.state,
    required this.currentIndex,
    required this.remainingHearts,
    required this.comboStreak,
    required this.correctCount,
    required this.hasUsedSilenceForgiveness,
    this.freezeExpiresAtMs,
    required this.accuracyRatio,
    required this.xpEarned,
    required this.heartsLost,
    required this.startedAtMs,
    this.completedAtMs,
    required this.syncStatus,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (!nullToAbsent || id != null) {
      map['id'] = Variable<String>(id);
    }
    map['user_id'] = Variable<String>(userId);
    map['state'] = Variable<String>(state);
    map['current_index'] = Variable<int>(currentIndex);
    map['remaining_hearts'] = Variable<int>(remainingHearts);
    map['combo_streak'] = Variable<int>(comboStreak);
    map['correct_count'] = Variable<int>(correctCount);
    map['has_used_silence_forgiveness'] = Variable<int>(
      hasUsedSilenceForgiveness,
    );
    if (!nullToAbsent || freezeExpiresAtMs != null) {
      map['freeze_expires_at_ms'] = Variable<int>(freezeExpiresAtMs);
    }
    map['accuracy_ratio'] = Variable<double>(accuracyRatio);
    map['xp_earned'] = Variable<int>(xpEarned);
    map['hearts_lost'] = Variable<int>(heartsLost);
    map['started_at_ms'] = Variable<int>(startedAtMs);
    if (!nullToAbsent || completedAtMs != null) {
      map['completed_at_ms'] = Variable<int>(completedAtMs);
    }
    map['sync_status'] = Variable<String>(syncStatus);
    return map;
  }

  LocalLessonSessionsCompanion toCompanion(bool nullToAbsent) {
    return LocalLessonSessionsCompanion(
      id: id == null && nullToAbsent ? const Value.absent() : Value(id),
      userId: Value(userId),
      state: Value(state),
      currentIndex: Value(currentIndex),
      remainingHearts: Value(remainingHearts),
      comboStreak: Value(comboStreak),
      correctCount: Value(correctCount),
      hasUsedSilenceForgiveness: Value(hasUsedSilenceForgiveness),
      freezeExpiresAtMs: freezeExpiresAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(freezeExpiresAtMs),
      accuracyRatio: Value(accuracyRatio),
      xpEarned: Value(xpEarned),
      heartsLost: Value(heartsLost),
      startedAtMs: Value(startedAtMs),
      completedAtMs: completedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(completedAtMs),
      syncStatus: Value(syncStatus),
    );
  }

  factory LocalLessonSession.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalLessonSession(
      id: serializer.fromJson<String?>(json['id']),
      userId: serializer.fromJson<String>(json['user_id']),
      state: serializer.fromJson<String>(json['state']),
      currentIndex: serializer.fromJson<int>(json['current_index']),
      remainingHearts: serializer.fromJson<int>(json['remaining_hearts']),
      comboStreak: serializer.fromJson<int>(json['combo_streak']),
      correctCount: serializer.fromJson<int>(json['correct_count']),
      hasUsedSilenceForgiveness: serializer.fromJson<int>(
        json['has_used_silence_forgiveness'],
      ),
      freezeExpiresAtMs: serializer.fromJson<int?>(
        json['freeze_expires_at_ms'],
      ),
      accuracyRatio: serializer.fromJson<double>(json['accuracy_ratio']),
      xpEarned: serializer.fromJson<int>(json['xp_earned']),
      heartsLost: serializer.fromJson<int>(json['hearts_lost']),
      startedAtMs: serializer.fromJson<int>(json['started_at_ms']),
      completedAtMs: serializer.fromJson<int?>(json['completed_at_ms']),
      syncStatus: serializer.fromJson<String>(json['sync_status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String?>(id),
      'user_id': serializer.toJson<String>(userId),
      'state': serializer.toJson<String>(state),
      'current_index': serializer.toJson<int>(currentIndex),
      'remaining_hearts': serializer.toJson<int>(remainingHearts),
      'combo_streak': serializer.toJson<int>(comboStreak),
      'correct_count': serializer.toJson<int>(correctCount),
      'has_used_silence_forgiveness': serializer.toJson<int>(
        hasUsedSilenceForgiveness,
      ),
      'freeze_expires_at_ms': serializer.toJson<int?>(freezeExpiresAtMs),
      'accuracy_ratio': serializer.toJson<double>(accuracyRatio),
      'xp_earned': serializer.toJson<int>(xpEarned),
      'hearts_lost': serializer.toJson<int>(heartsLost),
      'started_at_ms': serializer.toJson<int>(startedAtMs),
      'completed_at_ms': serializer.toJson<int?>(completedAtMs),
      'sync_status': serializer.toJson<String>(syncStatus),
    };
  }

  LocalLessonSession copyWith({
    Value<String?> id = const Value.absent(),
    String? userId,
    String? state,
    int? currentIndex,
    int? remainingHearts,
    int? comboStreak,
    int? correctCount,
    int? hasUsedSilenceForgiveness,
    Value<int?> freezeExpiresAtMs = const Value.absent(),
    double? accuracyRatio,
    int? xpEarned,
    int? heartsLost,
    int? startedAtMs,
    Value<int?> completedAtMs = const Value.absent(),
    String? syncStatus,
  }) => LocalLessonSession(
    id: id.present ? id.value : this.id,
    userId: userId ?? this.userId,
    state: state ?? this.state,
    currentIndex: currentIndex ?? this.currentIndex,
    remainingHearts: remainingHearts ?? this.remainingHearts,
    comboStreak: comboStreak ?? this.comboStreak,
    correctCount: correctCount ?? this.correctCount,
    hasUsedSilenceForgiveness:
        hasUsedSilenceForgiveness ?? this.hasUsedSilenceForgiveness,
    freezeExpiresAtMs: freezeExpiresAtMs.present
        ? freezeExpiresAtMs.value
        : this.freezeExpiresAtMs,
    accuracyRatio: accuracyRatio ?? this.accuracyRatio,
    xpEarned: xpEarned ?? this.xpEarned,
    heartsLost: heartsLost ?? this.heartsLost,
    startedAtMs: startedAtMs ?? this.startedAtMs,
    completedAtMs: completedAtMs.present
        ? completedAtMs.value
        : this.completedAtMs,
    syncStatus: syncStatus ?? this.syncStatus,
  );
  LocalLessonSession copyWithCompanion(LocalLessonSessionsCompanion data) {
    return LocalLessonSession(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      state: data.state.present ? data.state.value : this.state,
      currentIndex: data.currentIndex.present
          ? data.currentIndex.value
          : this.currentIndex,
      remainingHearts: data.remainingHearts.present
          ? data.remainingHearts.value
          : this.remainingHearts,
      comboStreak: data.comboStreak.present
          ? data.comboStreak.value
          : this.comboStreak,
      correctCount: data.correctCount.present
          ? data.correctCount.value
          : this.correctCount,
      hasUsedSilenceForgiveness: data.hasUsedSilenceForgiveness.present
          ? data.hasUsedSilenceForgiveness.value
          : this.hasUsedSilenceForgiveness,
      freezeExpiresAtMs: data.freezeExpiresAtMs.present
          ? data.freezeExpiresAtMs.value
          : this.freezeExpiresAtMs,
      accuracyRatio: data.accuracyRatio.present
          ? data.accuracyRatio.value
          : this.accuracyRatio,
      xpEarned: data.xpEarned.present ? data.xpEarned.value : this.xpEarned,
      heartsLost: data.heartsLost.present
          ? data.heartsLost.value
          : this.heartsLost,
      startedAtMs: data.startedAtMs.present
          ? data.startedAtMs.value
          : this.startedAtMs,
      completedAtMs: data.completedAtMs.present
          ? data.completedAtMs.value
          : this.completedAtMs,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalLessonSession(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('state: $state, ')
          ..write('currentIndex: $currentIndex, ')
          ..write('remainingHearts: $remainingHearts, ')
          ..write('comboStreak: $comboStreak, ')
          ..write('correctCount: $correctCount, ')
          ..write('hasUsedSilenceForgiveness: $hasUsedSilenceForgiveness, ')
          ..write('freezeExpiresAtMs: $freezeExpiresAtMs, ')
          ..write('accuracyRatio: $accuracyRatio, ')
          ..write('xpEarned: $xpEarned, ')
          ..write('heartsLost: $heartsLost, ')
          ..write('startedAtMs: $startedAtMs, ')
          ..write('completedAtMs: $completedAtMs, ')
          ..write('syncStatus: $syncStatus')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    state,
    currentIndex,
    remainingHearts,
    comboStreak,
    correctCount,
    hasUsedSilenceForgiveness,
    freezeExpiresAtMs,
    accuracyRatio,
    xpEarned,
    heartsLost,
    startedAtMs,
    completedAtMs,
    syncStatus,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalLessonSession &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.state == this.state &&
          other.currentIndex == this.currentIndex &&
          other.remainingHearts == this.remainingHearts &&
          other.comboStreak == this.comboStreak &&
          other.correctCount == this.correctCount &&
          other.hasUsedSilenceForgiveness == this.hasUsedSilenceForgiveness &&
          other.freezeExpiresAtMs == this.freezeExpiresAtMs &&
          other.accuracyRatio == this.accuracyRatio &&
          other.xpEarned == this.xpEarned &&
          other.heartsLost == this.heartsLost &&
          other.startedAtMs == this.startedAtMs &&
          other.completedAtMs == this.completedAtMs &&
          other.syncStatus == this.syncStatus);
}

class LocalLessonSessionsCompanion extends UpdateCompanion<LocalLessonSession> {
  final Value<String?> id;
  final Value<String> userId;
  final Value<String> state;
  final Value<int> currentIndex;
  final Value<int> remainingHearts;
  final Value<int> comboStreak;
  final Value<int> correctCount;
  final Value<int> hasUsedSilenceForgiveness;
  final Value<int?> freezeExpiresAtMs;
  final Value<double> accuracyRatio;
  final Value<int> xpEarned;
  final Value<int> heartsLost;
  final Value<int> startedAtMs;
  final Value<int?> completedAtMs;
  final Value<String> syncStatus;
  final Value<int> rowid;
  const LocalLessonSessionsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.state = const Value.absent(),
    this.currentIndex = const Value.absent(),
    this.remainingHearts = const Value.absent(),
    this.comboStreak = const Value.absent(),
    this.correctCount = const Value.absent(),
    this.hasUsedSilenceForgiveness = const Value.absent(),
    this.freezeExpiresAtMs = const Value.absent(),
    this.accuracyRatio = const Value.absent(),
    this.xpEarned = const Value.absent(),
    this.heartsLost = const Value.absent(),
    this.startedAtMs = const Value.absent(),
    this.completedAtMs = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalLessonSessionsCompanion.insert({
    this.id = const Value.absent(),
    required String userId,
    required String state,
    this.currentIndex = const Value.absent(),
    this.remainingHearts = const Value.absent(),
    this.comboStreak = const Value.absent(),
    this.correctCount = const Value.absent(),
    this.hasUsedSilenceForgiveness = const Value.absent(),
    this.freezeExpiresAtMs = const Value.absent(),
    this.accuracyRatio = const Value.absent(),
    this.xpEarned = const Value.absent(),
    this.heartsLost = const Value.absent(),
    required int startedAtMs,
    this.completedAtMs = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       state = Value(state),
       startedAtMs = Value(startedAtMs);
  static Insertable<LocalLessonSession> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? state,
    Expression<int>? currentIndex,
    Expression<int>? remainingHearts,
    Expression<int>? comboStreak,
    Expression<int>? correctCount,
    Expression<int>? hasUsedSilenceForgiveness,
    Expression<int>? freezeExpiresAtMs,
    Expression<double>? accuracyRatio,
    Expression<int>? xpEarned,
    Expression<int>? heartsLost,
    Expression<int>? startedAtMs,
    Expression<int>? completedAtMs,
    Expression<String>? syncStatus,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (state != null) 'state': state,
      if (currentIndex != null) 'current_index': currentIndex,
      if (remainingHearts != null) 'remaining_hearts': remainingHearts,
      if (comboStreak != null) 'combo_streak': comboStreak,
      if (correctCount != null) 'correct_count': correctCount,
      if (hasUsedSilenceForgiveness != null)
        'has_used_silence_forgiveness': hasUsedSilenceForgiveness,
      if (freezeExpiresAtMs != null) 'freeze_expires_at_ms': freezeExpiresAtMs,
      if (accuracyRatio != null) 'accuracy_ratio': accuracyRatio,
      if (xpEarned != null) 'xp_earned': xpEarned,
      if (heartsLost != null) 'hearts_lost': heartsLost,
      if (startedAtMs != null) 'started_at_ms': startedAtMs,
      if (completedAtMs != null) 'completed_at_ms': completedAtMs,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalLessonSessionsCompanion copyWith({
    Value<String?>? id,
    Value<String>? userId,
    Value<String>? state,
    Value<int>? currentIndex,
    Value<int>? remainingHearts,
    Value<int>? comboStreak,
    Value<int>? correctCount,
    Value<int>? hasUsedSilenceForgiveness,
    Value<int?>? freezeExpiresAtMs,
    Value<double>? accuracyRatio,
    Value<int>? xpEarned,
    Value<int>? heartsLost,
    Value<int>? startedAtMs,
    Value<int?>? completedAtMs,
    Value<String>? syncStatus,
    Value<int>? rowid,
  }) {
    return LocalLessonSessionsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      state: state ?? this.state,
      currentIndex: currentIndex ?? this.currentIndex,
      remainingHearts: remainingHearts ?? this.remainingHearts,
      comboStreak: comboStreak ?? this.comboStreak,
      correctCount: correctCount ?? this.correctCount,
      hasUsedSilenceForgiveness:
          hasUsedSilenceForgiveness ?? this.hasUsedSilenceForgiveness,
      freezeExpiresAtMs: freezeExpiresAtMs ?? this.freezeExpiresAtMs,
      accuracyRatio: accuracyRatio ?? this.accuracyRatio,
      xpEarned: xpEarned ?? this.xpEarned,
      heartsLost: heartsLost ?? this.heartsLost,
      startedAtMs: startedAtMs ?? this.startedAtMs,
      completedAtMs: completedAtMs ?? this.completedAtMs,
      syncStatus: syncStatus ?? this.syncStatus,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (currentIndex.present) {
      map['current_index'] = Variable<int>(currentIndex.value);
    }
    if (remainingHearts.present) {
      map['remaining_hearts'] = Variable<int>(remainingHearts.value);
    }
    if (comboStreak.present) {
      map['combo_streak'] = Variable<int>(comboStreak.value);
    }
    if (correctCount.present) {
      map['correct_count'] = Variable<int>(correctCount.value);
    }
    if (hasUsedSilenceForgiveness.present) {
      map['has_used_silence_forgiveness'] = Variable<int>(
        hasUsedSilenceForgiveness.value,
      );
    }
    if (freezeExpiresAtMs.present) {
      map['freeze_expires_at_ms'] = Variable<int>(freezeExpiresAtMs.value);
    }
    if (accuracyRatio.present) {
      map['accuracy_ratio'] = Variable<double>(accuracyRatio.value);
    }
    if (xpEarned.present) {
      map['xp_earned'] = Variable<int>(xpEarned.value);
    }
    if (heartsLost.present) {
      map['hearts_lost'] = Variable<int>(heartsLost.value);
    }
    if (startedAtMs.present) {
      map['started_at_ms'] = Variable<int>(startedAtMs.value);
    }
    if (completedAtMs.present) {
      map['completed_at_ms'] = Variable<int>(completedAtMs.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<String>(syncStatus.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalLessonSessionsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('state: $state, ')
          ..write('currentIndex: $currentIndex, ')
          ..write('remainingHearts: $remainingHearts, ')
          ..write('comboStreak: $comboStreak, ')
          ..write('correctCount: $correctCount, ')
          ..write('hasUsedSilenceForgiveness: $hasUsedSilenceForgiveness, ')
          ..write('freezeExpiresAtMs: $freezeExpiresAtMs, ')
          ..write('accuracyRatio: $accuracyRatio, ')
          ..write('xpEarned: $xpEarned, ')
          ..write('heartsLost: $heartsLost, ')
          ..write('startedAtMs: $startedAtMs, ')
          ..write('completedAtMs: $completedAtMs, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalLessonSessionItems extends Table
    with TableInfo<LocalLessonSessionItems, LocalLessonSessionItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalLessonSessionItems(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _lessonIdMeta = const VerificationMeta(
    'lessonId',
  );
  late final GeneratedColumn<String> lessonId = GeneratedColumn<String>(
    'lesson_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_lesson_sessions(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _slotIndexMeta = const VerificationMeta(
    'slotIndex',
  );
  late final GeneratedColumn<int> slotIndex = GeneratedColumn<int>(
    'slot_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (slot_index BETWEEN 0 AND 6)',
  );
  static const VerificationMeta _exerciseIdMeta = const VerificationMeta(
    'exerciseId',
  );
  late final GeneratedColumn<String> exerciseId = GeneratedColumn<String>(
    'exercise_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES cached_exercises(id) ON DELETE RESTRICT',
  );
  static const VerificationMeta _exerciseTypeMeta = const VerificationMeta(
    'exerciseType',
  );
  late final GeneratedColumn<String> exerciseType = GeneratedColumn<String>(
    'exercise_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (exercise_type IN (\'matching_pairs\', \'multiple_choice\', \'word_order\', \'fill_blank\', \'listening\', \'translation\', \'speaking\'))',
  );
  static const VerificationMeta _topicMeta = const VerificationMeta('topic');
  late final GeneratedColumn<String> topic = GeneratedColumn<String>(
    'topic',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _questionMeta = const VerificationMeta(
    'question',
  );
  late final GeneratedColumn<String> question = GeneratedColumn<String>(
    'question',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _correctAnswerMeta = const VerificationMeta(
    'correctAnswer',
  );
  late final GeneratedColumn<String> correctAnswer = GeneratedColumn<String>(
    'correct_answer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  static const VerificationMeta _acceptableAnswersJsonMeta =
      const VerificationMeta('acceptableAnswersJson');
  late final GeneratedColumn<String> acceptableAnswersJson =
      GeneratedColumn<String>(
        'acceptable_answers_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: 'NOT NULL DEFAULT \'[]\'',
        defaultValue: const CustomExpression('\'[]\''),
      );
  static const VerificationMeta _distractorsJsonMeta = const VerificationMeta(
    'distractorsJson',
  );
  late final GeneratedColumn<String> distractorsJson = GeneratedColumn<String>(
    'distractors_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'[]\'',
    defaultValue: const CustomExpression('\'[]\''),
  );
  static const VerificationMeta _optionsJsonMeta = const VerificationMeta(
    'optionsJson',
  );
  late final GeneratedColumn<String> optionsJson = GeneratedColumn<String>(
    'options_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'[]\'',
    defaultValue: const CustomExpression('\'[]\''),
  );
  static const VerificationMeta _matchingPairsJsonMeta = const VerificationMeta(
    'matchingPairsJson',
  );
  late final GeneratedColumn<String> matchingPairsJson =
      GeneratedColumn<String>(
        'matching_pairs_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: '',
      );
  static const VerificationMeta _audioTextMeta = const VerificationMeta(
    'audioText',
  );
  late final GeneratedColumn<String> audioText = GeneratedColumn<String>(
    'audio_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _explanationMeta = const VerificationMeta(
    'explanation',
  );
  late final GeneratedColumn<String> explanation = GeneratedColumn<String>(
    'explanation',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _selectionModeMeta = const VerificationMeta(
    'selectionMode',
  );
  late final GeneratedColumn<String> selectionMode = GeneratedColumn<String>(
    'selection_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'single\' CHECK (selection_mode IN (\'single\', \'multiple\'))',
    defaultValue: const CustomExpression('\'single\''),
  );
  static const VerificationMeta _difficultyEloMeta = const VerificationMeta(
    'difficultyElo',
  );
  late final GeneratedColumn<int> difficultyElo = GeneratedColumn<int>(
    'difficulty_elo',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000)',
  );
  static const VerificationMeta _cefrLevelMeta = const VerificationMeta(
    'cefrLevel',
  );
  late final GeneratedColumn<String> cefrLevel = GeneratedColumn<String>(
    'cefr_level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (cefr_level IN (\'A1\', \'A2\', \'B1\', \'B2\', \'C1\', \'C2\'))',
  );
  @override
  List<GeneratedColumn> get $columns => [
    lessonId,
    slotIndex,
    exerciseId,
    exerciseType,
    topic,
    question,
    correctAnswer,
    acceptableAnswersJson,
    distractorsJson,
    optionsJson,
    matchingPairsJson,
    audioText,
    explanation,
    selectionMode,
    difficultyElo,
    cefrLevel,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_lesson_session_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalLessonSessionItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('lesson_id')) {
      context.handle(
        _lessonIdMeta,
        lessonId.isAcceptableOrUnknown(data['lesson_id']!, _lessonIdMeta),
      );
    } else if (isInserting) {
      context.missing(_lessonIdMeta);
    }
    if (data.containsKey('slot_index')) {
      context.handle(
        _slotIndexMeta,
        slotIndex.isAcceptableOrUnknown(data['slot_index']!, _slotIndexMeta),
      );
    } else if (isInserting) {
      context.missing(_slotIndexMeta);
    }
    if (data.containsKey('exercise_id')) {
      context.handle(
        _exerciseIdMeta,
        exerciseId.isAcceptableOrUnknown(data['exercise_id']!, _exerciseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_exerciseIdMeta);
    }
    if (data.containsKey('exercise_type')) {
      context.handle(
        _exerciseTypeMeta,
        exerciseType.isAcceptableOrUnknown(
          data['exercise_type']!,
          _exerciseTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_exerciseTypeMeta);
    }
    if (data.containsKey('topic')) {
      context.handle(
        _topicMeta,
        topic.isAcceptableOrUnknown(data['topic']!, _topicMeta),
      );
    } else if (isInserting) {
      context.missing(_topicMeta);
    }
    if (data.containsKey('question')) {
      context.handle(
        _questionMeta,
        question.isAcceptableOrUnknown(data['question']!, _questionMeta),
      );
    } else if (isInserting) {
      context.missing(_questionMeta);
    }
    if (data.containsKey('correct_answer')) {
      context.handle(
        _correctAnswerMeta,
        correctAnswer.isAcceptableOrUnknown(
          data['correct_answer']!,
          _correctAnswerMeta,
        ),
      );
    }
    if (data.containsKey('acceptable_answers_json')) {
      context.handle(
        _acceptableAnswersJsonMeta,
        acceptableAnswersJson.isAcceptableOrUnknown(
          data['acceptable_answers_json']!,
          _acceptableAnswersJsonMeta,
        ),
      );
    }
    if (data.containsKey('distractors_json')) {
      context.handle(
        _distractorsJsonMeta,
        distractorsJson.isAcceptableOrUnknown(
          data['distractors_json']!,
          _distractorsJsonMeta,
        ),
      );
    }
    if (data.containsKey('options_json')) {
      context.handle(
        _optionsJsonMeta,
        optionsJson.isAcceptableOrUnknown(
          data['options_json']!,
          _optionsJsonMeta,
        ),
      );
    }
    if (data.containsKey('matching_pairs_json')) {
      context.handle(
        _matchingPairsJsonMeta,
        matchingPairsJson.isAcceptableOrUnknown(
          data['matching_pairs_json']!,
          _matchingPairsJsonMeta,
        ),
      );
    }
    if (data.containsKey('audio_text')) {
      context.handle(
        _audioTextMeta,
        audioText.isAcceptableOrUnknown(data['audio_text']!, _audioTextMeta),
      );
    }
    if (data.containsKey('explanation')) {
      context.handle(
        _explanationMeta,
        explanation.isAcceptableOrUnknown(
          data['explanation']!,
          _explanationMeta,
        ),
      );
    }
    if (data.containsKey('selection_mode')) {
      context.handle(
        _selectionModeMeta,
        selectionMode.isAcceptableOrUnknown(
          data['selection_mode']!,
          _selectionModeMeta,
        ),
      );
    }
    if (data.containsKey('difficulty_elo')) {
      context.handle(
        _difficultyEloMeta,
        difficultyElo.isAcceptableOrUnknown(
          data['difficulty_elo']!,
          _difficultyEloMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_difficultyEloMeta);
    }
    if (data.containsKey('cefr_level')) {
      context.handle(
        _cefrLevelMeta,
        cefrLevel.isAcceptableOrUnknown(data['cefr_level']!, _cefrLevelMeta),
      );
    } else if (isInserting) {
      context.missing(_cefrLevelMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {lessonId, slotIndex};
  @override
  LocalLessonSessionItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalLessonSessionItem(
      lessonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lesson_id'],
      )!,
      slotIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}slot_index'],
      )!,
      exerciseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exercise_id'],
      )!,
      exerciseType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}exercise_type'],
      )!,
      topic: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}topic'],
      )!,
      question: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}question'],
      )!,
      correctAnswer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}correct_answer'],
      )!,
      acceptableAnswersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}acceptable_answers_json'],
      )!,
      distractorsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}distractors_json'],
      )!,
      optionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}options_json'],
      )!,
      matchingPairsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}matching_pairs_json'],
      ),
      audioText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}audio_text'],
      ),
      explanation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}explanation'],
      ),
      selectionMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}selection_mode'],
      )!,
      difficultyElo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}difficulty_elo'],
      )!,
      cefrLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cefr_level'],
      )!,
    );
  }

  @override
  LocalLessonSessionItems createAlias(String alias) {
    return LocalLessonSessionItems(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY (lesson_id, slot_index)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class LocalLessonSessionItem extends DataClass
    implements Insertable<LocalLessonSessionItem> {
  final String lessonId;
  final int slotIndex;
  final String exerciseId;
  final String exerciseType;
  final String topic;
  final String question;
  final String correctAnswer;
  final String acceptableAnswersJson;
  final String distractorsJson;
  final String optionsJson;
  final String? matchingPairsJson;
  final String? audioText;
  final String? explanation;
  final String selectionMode;
  final int difficultyElo;
  final String cefrLevel;
  const LocalLessonSessionItem({
    required this.lessonId,
    required this.slotIndex,
    required this.exerciseId,
    required this.exerciseType,
    required this.topic,
    required this.question,
    required this.correctAnswer,
    required this.acceptableAnswersJson,
    required this.distractorsJson,
    required this.optionsJson,
    this.matchingPairsJson,
    this.audioText,
    this.explanation,
    required this.selectionMode,
    required this.difficultyElo,
    required this.cefrLevel,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['lesson_id'] = Variable<String>(lessonId);
    map['slot_index'] = Variable<int>(slotIndex);
    map['exercise_id'] = Variable<String>(exerciseId);
    map['exercise_type'] = Variable<String>(exerciseType);
    map['topic'] = Variable<String>(topic);
    map['question'] = Variable<String>(question);
    map['correct_answer'] = Variable<String>(correctAnswer);
    map['acceptable_answers_json'] = Variable<String>(acceptableAnswersJson);
    map['distractors_json'] = Variable<String>(distractorsJson);
    map['options_json'] = Variable<String>(optionsJson);
    if (!nullToAbsent || matchingPairsJson != null) {
      map['matching_pairs_json'] = Variable<String>(matchingPairsJson);
    }
    if (!nullToAbsent || audioText != null) {
      map['audio_text'] = Variable<String>(audioText);
    }
    if (!nullToAbsent || explanation != null) {
      map['explanation'] = Variable<String>(explanation);
    }
    map['selection_mode'] = Variable<String>(selectionMode);
    map['difficulty_elo'] = Variable<int>(difficultyElo);
    map['cefr_level'] = Variable<String>(cefrLevel);
    return map;
  }

  LocalLessonSessionItemsCompanion toCompanion(bool nullToAbsent) {
    return LocalLessonSessionItemsCompanion(
      lessonId: Value(lessonId),
      slotIndex: Value(slotIndex),
      exerciseId: Value(exerciseId),
      exerciseType: Value(exerciseType),
      topic: Value(topic),
      question: Value(question),
      correctAnswer: Value(correctAnswer),
      acceptableAnswersJson: Value(acceptableAnswersJson),
      distractorsJson: Value(distractorsJson),
      optionsJson: Value(optionsJson),
      matchingPairsJson: matchingPairsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(matchingPairsJson),
      audioText: audioText == null && nullToAbsent
          ? const Value.absent()
          : Value(audioText),
      explanation: explanation == null && nullToAbsent
          ? const Value.absent()
          : Value(explanation),
      selectionMode: Value(selectionMode),
      difficultyElo: Value(difficultyElo),
      cefrLevel: Value(cefrLevel),
    );
  }

  factory LocalLessonSessionItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalLessonSessionItem(
      lessonId: serializer.fromJson<String>(json['lesson_id']),
      slotIndex: serializer.fromJson<int>(json['slot_index']),
      exerciseId: serializer.fromJson<String>(json['exercise_id']),
      exerciseType: serializer.fromJson<String>(json['exercise_type']),
      topic: serializer.fromJson<String>(json['topic']),
      question: serializer.fromJson<String>(json['question']),
      correctAnswer: serializer.fromJson<String>(json['correct_answer']),
      acceptableAnswersJson: serializer.fromJson<String>(
        json['acceptable_answers_json'],
      ),
      distractorsJson: serializer.fromJson<String>(json['distractors_json']),
      optionsJson: serializer.fromJson<String>(json['options_json']),
      matchingPairsJson: serializer.fromJson<String?>(
        json['matching_pairs_json'],
      ),
      audioText: serializer.fromJson<String?>(json['audio_text']),
      explanation: serializer.fromJson<String?>(json['explanation']),
      selectionMode: serializer.fromJson<String>(json['selection_mode']),
      difficultyElo: serializer.fromJson<int>(json['difficulty_elo']),
      cefrLevel: serializer.fromJson<String>(json['cefr_level']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'lesson_id': serializer.toJson<String>(lessonId),
      'slot_index': serializer.toJson<int>(slotIndex),
      'exercise_id': serializer.toJson<String>(exerciseId),
      'exercise_type': serializer.toJson<String>(exerciseType),
      'topic': serializer.toJson<String>(topic),
      'question': serializer.toJson<String>(question),
      'correct_answer': serializer.toJson<String>(correctAnswer),
      'acceptable_answers_json': serializer.toJson<String>(
        acceptableAnswersJson,
      ),
      'distractors_json': serializer.toJson<String>(distractorsJson),
      'options_json': serializer.toJson<String>(optionsJson),
      'matching_pairs_json': serializer.toJson<String?>(matchingPairsJson),
      'audio_text': serializer.toJson<String?>(audioText),
      'explanation': serializer.toJson<String?>(explanation),
      'selection_mode': serializer.toJson<String>(selectionMode),
      'difficulty_elo': serializer.toJson<int>(difficultyElo),
      'cefr_level': serializer.toJson<String>(cefrLevel),
    };
  }

  LocalLessonSessionItem copyWith({
    String? lessonId,
    int? slotIndex,
    String? exerciseId,
    String? exerciseType,
    String? topic,
    String? question,
    String? correctAnswer,
    String? acceptableAnswersJson,
    String? distractorsJson,
    String? optionsJson,
    Value<String?> matchingPairsJson = const Value.absent(),
    Value<String?> audioText = const Value.absent(),
    Value<String?> explanation = const Value.absent(),
    String? selectionMode,
    int? difficultyElo,
    String? cefrLevel,
  }) => LocalLessonSessionItem(
    lessonId: lessonId ?? this.lessonId,
    slotIndex: slotIndex ?? this.slotIndex,
    exerciseId: exerciseId ?? this.exerciseId,
    exerciseType: exerciseType ?? this.exerciseType,
    topic: topic ?? this.topic,
    question: question ?? this.question,
    correctAnswer: correctAnswer ?? this.correctAnswer,
    acceptableAnswersJson: acceptableAnswersJson ?? this.acceptableAnswersJson,
    distractorsJson: distractorsJson ?? this.distractorsJson,
    optionsJson: optionsJson ?? this.optionsJson,
    matchingPairsJson: matchingPairsJson.present
        ? matchingPairsJson.value
        : this.matchingPairsJson,
    audioText: audioText.present ? audioText.value : this.audioText,
    explanation: explanation.present ? explanation.value : this.explanation,
    selectionMode: selectionMode ?? this.selectionMode,
    difficultyElo: difficultyElo ?? this.difficultyElo,
    cefrLevel: cefrLevel ?? this.cefrLevel,
  );
  LocalLessonSessionItem copyWithCompanion(
    LocalLessonSessionItemsCompanion data,
  ) {
    return LocalLessonSessionItem(
      lessonId: data.lessonId.present ? data.lessonId.value : this.lessonId,
      slotIndex: data.slotIndex.present ? data.slotIndex.value : this.slotIndex,
      exerciseId: data.exerciseId.present
          ? data.exerciseId.value
          : this.exerciseId,
      exerciseType: data.exerciseType.present
          ? data.exerciseType.value
          : this.exerciseType,
      topic: data.topic.present ? data.topic.value : this.topic,
      question: data.question.present ? data.question.value : this.question,
      correctAnswer: data.correctAnswer.present
          ? data.correctAnswer.value
          : this.correctAnswer,
      acceptableAnswersJson: data.acceptableAnswersJson.present
          ? data.acceptableAnswersJson.value
          : this.acceptableAnswersJson,
      distractorsJson: data.distractorsJson.present
          ? data.distractorsJson.value
          : this.distractorsJson,
      optionsJson: data.optionsJson.present
          ? data.optionsJson.value
          : this.optionsJson,
      matchingPairsJson: data.matchingPairsJson.present
          ? data.matchingPairsJson.value
          : this.matchingPairsJson,
      audioText: data.audioText.present ? data.audioText.value : this.audioText,
      explanation: data.explanation.present
          ? data.explanation.value
          : this.explanation,
      selectionMode: data.selectionMode.present
          ? data.selectionMode.value
          : this.selectionMode,
      difficultyElo: data.difficultyElo.present
          ? data.difficultyElo.value
          : this.difficultyElo,
      cefrLevel: data.cefrLevel.present ? data.cefrLevel.value : this.cefrLevel,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalLessonSessionItem(')
          ..write('lessonId: $lessonId, ')
          ..write('slotIndex: $slotIndex, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('exerciseType: $exerciseType, ')
          ..write('topic: $topic, ')
          ..write('question: $question, ')
          ..write('correctAnswer: $correctAnswer, ')
          ..write('acceptableAnswersJson: $acceptableAnswersJson, ')
          ..write('distractorsJson: $distractorsJson, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('matchingPairsJson: $matchingPairsJson, ')
          ..write('audioText: $audioText, ')
          ..write('explanation: $explanation, ')
          ..write('selectionMode: $selectionMode, ')
          ..write('difficultyElo: $difficultyElo, ')
          ..write('cefrLevel: $cefrLevel')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    lessonId,
    slotIndex,
    exerciseId,
    exerciseType,
    topic,
    question,
    correctAnswer,
    acceptableAnswersJson,
    distractorsJson,
    optionsJson,
    matchingPairsJson,
    audioText,
    explanation,
    selectionMode,
    difficultyElo,
    cefrLevel,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalLessonSessionItem &&
          other.lessonId == this.lessonId &&
          other.slotIndex == this.slotIndex &&
          other.exerciseId == this.exerciseId &&
          other.exerciseType == this.exerciseType &&
          other.topic == this.topic &&
          other.question == this.question &&
          other.correctAnswer == this.correctAnswer &&
          other.acceptableAnswersJson == this.acceptableAnswersJson &&
          other.distractorsJson == this.distractorsJson &&
          other.optionsJson == this.optionsJson &&
          other.matchingPairsJson == this.matchingPairsJson &&
          other.audioText == this.audioText &&
          other.explanation == this.explanation &&
          other.selectionMode == this.selectionMode &&
          other.difficultyElo == this.difficultyElo &&
          other.cefrLevel == this.cefrLevel);
}

class LocalLessonSessionItemsCompanion
    extends UpdateCompanion<LocalLessonSessionItem> {
  final Value<String> lessonId;
  final Value<int> slotIndex;
  final Value<String> exerciseId;
  final Value<String> exerciseType;
  final Value<String> topic;
  final Value<String> question;
  final Value<String> correctAnswer;
  final Value<String> acceptableAnswersJson;
  final Value<String> distractorsJson;
  final Value<String> optionsJson;
  final Value<String?> matchingPairsJson;
  final Value<String?> audioText;
  final Value<String?> explanation;
  final Value<String> selectionMode;
  final Value<int> difficultyElo;
  final Value<String> cefrLevel;
  final Value<int> rowid;
  const LocalLessonSessionItemsCompanion({
    this.lessonId = const Value.absent(),
    this.slotIndex = const Value.absent(),
    this.exerciseId = const Value.absent(),
    this.exerciseType = const Value.absent(),
    this.topic = const Value.absent(),
    this.question = const Value.absent(),
    this.correctAnswer = const Value.absent(),
    this.acceptableAnswersJson = const Value.absent(),
    this.distractorsJson = const Value.absent(),
    this.optionsJson = const Value.absent(),
    this.matchingPairsJson = const Value.absent(),
    this.audioText = const Value.absent(),
    this.explanation = const Value.absent(),
    this.selectionMode = const Value.absent(),
    this.difficultyElo = const Value.absent(),
    this.cefrLevel = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalLessonSessionItemsCompanion.insert({
    required String lessonId,
    required int slotIndex,
    required String exerciseId,
    required String exerciseType,
    required String topic,
    required String question,
    this.correctAnswer = const Value.absent(),
    this.acceptableAnswersJson = const Value.absent(),
    this.distractorsJson = const Value.absent(),
    this.optionsJson = const Value.absent(),
    this.matchingPairsJson = const Value.absent(),
    this.audioText = const Value.absent(),
    this.explanation = const Value.absent(),
    this.selectionMode = const Value.absent(),
    required int difficultyElo,
    required String cefrLevel,
    this.rowid = const Value.absent(),
  }) : lessonId = Value(lessonId),
       slotIndex = Value(slotIndex),
       exerciseId = Value(exerciseId),
       exerciseType = Value(exerciseType),
       topic = Value(topic),
       question = Value(question),
       difficultyElo = Value(difficultyElo),
       cefrLevel = Value(cefrLevel);
  static Insertable<LocalLessonSessionItem> custom({
    Expression<String>? lessonId,
    Expression<int>? slotIndex,
    Expression<String>? exerciseId,
    Expression<String>? exerciseType,
    Expression<String>? topic,
    Expression<String>? question,
    Expression<String>? correctAnswer,
    Expression<String>? acceptableAnswersJson,
    Expression<String>? distractorsJson,
    Expression<String>? optionsJson,
    Expression<String>? matchingPairsJson,
    Expression<String>? audioText,
    Expression<String>? explanation,
    Expression<String>? selectionMode,
    Expression<int>? difficultyElo,
    Expression<String>? cefrLevel,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (lessonId != null) 'lesson_id': lessonId,
      if (slotIndex != null) 'slot_index': slotIndex,
      if (exerciseId != null) 'exercise_id': exerciseId,
      if (exerciseType != null) 'exercise_type': exerciseType,
      if (topic != null) 'topic': topic,
      if (question != null) 'question': question,
      if (correctAnswer != null) 'correct_answer': correctAnswer,
      if (acceptableAnswersJson != null)
        'acceptable_answers_json': acceptableAnswersJson,
      if (distractorsJson != null) 'distractors_json': distractorsJson,
      if (optionsJson != null) 'options_json': optionsJson,
      if (matchingPairsJson != null) 'matching_pairs_json': matchingPairsJson,
      if (audioText != null) 'audio_text': audioText,
      if (explanation != null) 'explanation': explanation,
      if (selectionMode != null) 'selection_mode': selectionMode,
      if (difficultyElo != null) 'difficulty_elo': difficultyElo,
      if (cefrLevel != null) 'cefr_level': cefrLevel,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalLessonSessionItemsCompanion copyWith({
    Value<String>? lessonId,
    Value<int>? slotIndex,
    Value<String>? exerciseId,
    Value<String>? exerciseType,
    Value<String>? topic,
    Value<String>? question,
    Value<String>? correctAnswer,
    Value<String>? acceptableAnswersJson,
    Value<String>? distractorsJson,
    Value<String>? optionsJson,
    Value<String?>? matchingPairsJson,
    Value<String?>? audioText,
    Value<String?>? explanation,
    Value<String>? selectionMode,
    Value<int>? difficultyElo,
    Value<String>? cefrLevel,
    Value<int>? rowid,
  }) {
    return LocalLessonSessionItemsCompanion(
      lessonId: lessonId ?? this.lessonId,
      slotIndex: slotIndex ?? this.slotIndex,
      exerciseId: exerciseId ?? this.exerciseId,
      exerciseType: exerciseType ?? this.exerciseType,
      topic: topic ?? this.topic,
      question: question ?? this.question,
      correctAnswer: correctAnswer ?? this.correctAnswer,
      acceptableAnswersJson:
          acceptableAnswersJson ?? this.acceptableAnswersJson,
      distractorsJson: distractorsJson ?? this.distractorsJson,
      optionsJson: optionsJson ?? this.optionsJson,
      matchingPairsJson: matchingPairsJson ?? this.matchingPairsJson,
      audioText: audioText ?? this.audioText,
      explanation: explanation ?? this.explanation,
      selectionMode: selectionMode ?? this.selectionMode,
      difficultyElo: difficultyElo ?? this.difficultyElo,
      cefrLevel: cefrLevel ?? this.cefrLevel,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (lessonId.present) {
      map['lesson_id'] = Variable<String>(lessonId.value);
    }
    if (slotIndex.present) {
      map['slot_index'] = Variable<int>(slotIndex.value);
    }
    if (exerciseId.present) {
      map['exercise_id'] = Variable<String>(exerciseId.value);
    }
    if (exerciseType.present) {
      map['exercise_type'] = Variable<String>(exerciseType.value);
    }
    if (topic.present) {
      map['topic'] = Variable<String>(topic.value);
    }
    if (question.present) {
      map['question'] = Variable<String>(question.value);
    }
    if (correctAnswer.present) {
      map['correct_answer'] = Variable<String>(correctAnswer.value);
    }
    if (acceptableAnswersJson.present) {
      map['acceptable_answers_json'] = Variable<String>(
        acceptableAnswersJson.value,
      );
    }
    if (distractorsJson.present) {
      map['distractors_json'] = Variable<String>(distractorsJson.value);
    }
    if (optionsJson.present) {
      map['options_json'] = Variable<String>(optionsJson.value);
    }
    if (matchingPairsJson.present) {
      map['matching_pairs_json'] = Variable<String>(matchingPairsJson.value);
    }
    if (audioText.present) {
      map['audio_text'] = Variable<String>(audioText.value);
    }
    if (explanation.present) {
      map['explanation'] = Variable<String>(explanation.value);
    }
    if (selectionMode.present) {
      map['selection_mode'] = Variable<String>(selectionMode.value);
    }
    if (difficultyElo.present) {
      map['difficulty_elo'] = Variable<int>(difficultyElo.value);
    }
    if (cefrLevel.present) {
      map['cefr_level'] = Variable<String>(cefrLevel.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalLessonSessionItemsCompanion(')
          ..write('lessonId: $lessonId, ')
          ..write('slotIndex: $slotIndex, ')
          ..write('exerciseId: $exerciseId, ')
          ..write('exerciseType: $exerciseType, ')
          ..write('topic: $topic, ')
          ..write('question: $question, ')
          ..write('correctAnswer: $correctAnswer, ')
          ..write('acceptableAnswersJson: $acceptableAnswersJson, ')
          ..write('distractorsJson: $distractorsJson, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('matchingPairsJson: $matchingPairsJson, ')
          ..write('audioText: $audioText, ')
          ..write('explanation: $explanation, ')
          ..write('selectionMode: $selectionMode, ')
          ..write('difficultyElo: $difficultyElo, ')
          ..write('cefrLevel: $cefrLevel, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class CachedQuests extends Table with TableInfo<CachedQuests, CachedQuest> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  CachedQuests(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY',
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE',
  );
  static const VerificationMeta _actionTypeMeta = const VerificationMeta(
    'actionType',
  );
  late final GeneratedColumn<String> actionType = GeneratedColumn<String>(
    'action_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (action_type IN (\'earn_xp\', \'complete_lessons\', \'perfect_answers\', \'speak_words\'))',
  );
  static const VerificationMeta _targetAmountMeta = const VerificationMeta(
    'targetAmount',
  );
  late final GeneratedColumn<int> targetAmount = GeneratedColumn<int>(
    'target_amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (target_amount > 0)',
  );
  static const VerificationMeta _currentAmountMeta = const VerificationMeta(
    'currentAmount',
  );
  late final GeneratedColumn<int> currentAmount = GeneratedColumn<int>(
    'current_amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (current_amount >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _rewardGemsMeta = const VerificationMeta(
    'rewardGems',
  );
  late final GeneratedColumn<int> rewardGems = GeneratedColumn<int>(
    'reward_gems',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (reward_gems >= 0)',
  );
  static const VerificationMeta _isCompletedMeta = const VerificationMeta(
    'isCompleted',
  );
  late final GeneratedColumn<int> isCompleted = GeneratedColumn<int>(
    'is_completed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (is_completed IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _rewardClaimedMeta = const VerificationMeta(
    'rewardClaimed',
  );
  late final GeneratedColumn<int> rewardClaimed = GeneratedColumn<int>(
    'reward_claimed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (reward_claimed IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _expiresAtMsMeta = const VerificationMeta(
    'expiresAtMs',
  );
  late final GeneratedColumn<int> expiresAtMs = GeneratedColumn<int>(
    'expires_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    actionType,
    targetAmount,
    currentAmount,
    rewardGems,
    isCompleted,
    rewardClaimed,
    expiresAtMs,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_quests';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedQuest> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('action_type')) {
      context.handle(
        _actionTypeMeta,
        actionType.isAcceptableOrUnknown(data['action_type']!, _actionTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_actionTypeMeta);
    }
    if (data.containsKey('target_amount')) {
      context.handle(
        _targetAmountMeta,
        targetAmount.isAcceptableOrUnknown(
          data['target_amount']!,
          _targetAmountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetAmountMeta);
    }
    if (data.containsKey('current_amount')) {
      context.handle(
        _currentAmountMeta,
        currentAmount.isAcceptableOrUnknown(
          data['current_amount']!,
          _currentAmountMeta,
        ),
      );
    }
    if (data.containsKey('reward_gems')) {
      context.handle(
        _rewardGemsMeta,
        rewardGems.isAcceptableOrUnknown(data['reward_gems']!, _rewardGemsMeta),
      );
    } else if (isInserting) {
      context.missing(_rewardGemsMeta);
    }
    if (data.containsKey('is_completed')) {
      context.handle(
        _isCompletedMeta,
        isCompleted.isAcceptableOrUnknown(
          data['is_completed']!,
          _isCompletedMeta,
        ),
      );
    }
    if (data.containsKey('reward_claimed')) {
      context.handle(
        _rewardClaimedMeta,
        rewardClaimed.isAcceptableOrUnknown(
          data['reward_claimed']!,
          _rewardClaimedMeta,
        ),
      );
    }
    if (data.containsKey('expires_at_ms')) {
      context.handle(
        _expiresAtMsMeta,
        expiresAtMs.isAcceptableOrUnknown(
          data['expires_at_ms']!,
          _expiresAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_expiresAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedQuest map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedQuest(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      ),
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      actionType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_type'],
      )!,
      targetAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_amount'],
      )!,
      currentAmount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_amount'],
      )!,
      rewardGems: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reward_gems'],
      )!,
      isCompleted: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_completed'],
      )!,
      rewardClaimed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reward_claimed'],
      )!,
      expiresAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expires_at_ms'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  CachedQuests createAlias(String alias) {
    return CachedQuests(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class CachedQuest extends DataClass implements Insertable<CachedQuest> {
  final String? id;
  final String userId;
  final String actionType;
  final int targetAmount;
  final int currentAmount;
  final int rewardGems;
  final int isCompleted;
  final int rewardClaimed;
  final int expiresAtMs;
  final int updatedAtMs;
  const CachedQuest({
    this.id,
    required this.userId,
    required this.actionType,
    required this.targetAmount,
    required this.currentAmount,
    required this.rewardGems,
    required this.isCompleted,
    required this.rewardClaimed,
    required this.expiresAtMs,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (!nullToAbsent || id != null) {
      map['id'] = Variable<String>(id);
    }
    map['user_id'] = Variable<String>(userId);
    map['action_type'] = Variable<String>(actionType);
    map['target_amount'] = Variable<int>(targetAmount);
    map['current_amount'] = Variable<int>(currentAmount);
    map['reward_gems'] = Variable<int>(rewardGems);
    map['is_completed'] = Variable<int>(isCompleted);
    map['reward_claimed'] = Variable<int>(rewardClaimed);
    map['expires_at_ms'] = Variable<int>(expiresAtMs);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  CachedQuestsCompanion toCompanion(bool nullToAbsent) {
    return CachedQuestsCompanion(
      id: id == null && nullToAbsent ? const Value.absent() : Value(id),
      userId: Value(userId),
      actionType: Value(actionType),
      targetAmount: Value(targetAmount),
      currentAmount: Value(currentAmount),
      rewardGems: Value(rewardGems),
      isCompleted: Value(isCompleted),
      rewardClaimed: Value(rewardClaimed),
      expiresAtMs: Value(expiresAtMs),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory CachedQuest.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedQuest(
      id: serializer.fromJson<String?>(json['id']),
      userId: serializer.fromJson<String>(json['user_id']),
      actionType: serializer.fromJson<String>(json['action_type']),
      targetAmount: serializer.fromJson<int>(json['target_amount']),
      currentAmount: serializer.fromJson<int>(json['current_amount']),
      rewardGems: serializer.fromJson<int>(json['reward_gems']),
      isCompleted: serializer.fromJson<int>(json['is_completed']),
      rewardClaimed: serializer.fromJson<int>(json['reward_claimed']),
      expiresAtMs: serializer.fromJson<int>(json['expires_at_ms']),
      updatedAtMs: serializer.fromJson<int>(json['updated_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String?>(id),
      'user_id': serializer.toJson<String>(userId),
      'action_type': serializer.toJson<String>(actionType),
      'target_amount': serializer.toJson<int>(targetAmount),
      'current_amount': serializer.toJson<int>(currentAmount),
      'reward_gems': serializer.toJson<int>(rewardGems),
      'is_completed': serializer.toJson<int>(isCompleted),
      'reward_claimed': serializer.toJson<int>(rewardClaimed),
      'expires_at_ms': serializer.toJson<int>(expiresAtMs),
      'updated_at_ms': serializer.toJson<int>(updatedAtMs),
    };
  }

  CachedQuest copyWith({
    Value<String?> id = const Value.absent(),
    String? userId,
    String? actionType,
    int? targetAmount,
    int? currentAmount,
    int? rewardGems,
    int? isCompleted,
    int? rewardClaimed,
    int? expiresAtMs,
    int? updatedAtMs,
  }) => CachedQuest(
    id: id.present ? id.value : this.id,
    userId: userId ?? this.userId,
    actionType: actionType ?? this.actionType,
    targetAmount: targetAmount ?? this.targetAmount,
    currentAmount: currentAmount ?? this.currentAmount,
    rewardGems: rewardGems ?? this.rewardGems,
    isCompleted: isCompleted ?? this.isCompleted,
    rewardClaimed: rewardClaimed ?? this.rewardClaimed,
    expiresAtMs: expiresAtMs ?? this.expiresAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  CachedQuest copyWithCompanion(CachedQuestsCompanion data) {
    return CachedQuest(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      actionType: data.actionType.present
          ? data.actionType.value
          : this.actionType,
      targetAmount: data.targetAmount.present
          ? data.targetAmount.value
          : this.targetAmount,
      currentAmount: data.currentAmount.present
          ? data.currentAmount.value
          : this.currentAmount,
      rewardGems: data.rewardGems.present
          ? data.rewardGems.value
          : this.rewardGems,
      isCompleted: data.isCompleted.present
          ? data.isCompleted.value
          : this.isCompleted,
      rewardClaimed: data.rewardClaimed.present
          ? data.rewardClaimed.value
          : this.rewardClaimed,
      expiresAtMs: data.expiresAtMs.present
          ? data.expiresAtMs.value
          : this.expiresAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedQuest(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('actionType: $actionType, ')
          ..write('targetAmount: $targetAmount, ')
          ..write('currentAmount: $currentAmount, ')
          ..write('rewardGems: $rewardGems, ')
          ..write('isCompleted: $isCompleted, ')
          ..write('rewardClaimed: $rewardClaimed, ')
          ..write('expiresAtMs: $expiresAtMs, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    actionType,
    targetAmount,
    currentAmount,
    rewardGems,
    isCompleted,
    rewardClaimed,
    expiresAtMs,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedQuest &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.actionType == this.actionType &&
          other.targetAmount == this.targetAmount &&
          other.currentAmount == this.currentAmount &&
          other.rewardGems == this.rewardGems &&
          other.isCompleted == this.isCompleted &&
          other.rewardClaimed == this.rewardClaimed &&
          other.expiresAtMs == this.expiresAtMs &&
          other.updatedAtMs == this.updatedAtMs);
}

class CachedQuestsCompanion extends UpdateCompanion<CachedQuest> {
  final Value<String?> id;
  final Value<String> userId;
  final Value<String> actionType;
  final Value<int> targetAmount;
  final Value<int> currentAmount;
  final Value<int> rewardGems;
  final Value<int> isCompleted;
  final Value<int> rewardClaimed;
  final Value<int> expiresAtMs;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const CachedQuestsCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.actionType = const Value.absent(),
    this.targetAmount = const Value.absent(),
    this.currentAmount = const Value.absent(),
    this.rewardGems = const Value.absent(),
    this.isCompleted = const Value.absent(),
    this.rewardClaimed = const Value.absent(),
    this.expiresAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedQuestsCompanion.insert({
    this.id = const Value.absent(),
    required String userId,
    required String actionType,
    required int targetAmount,
    this.currentAmount = const Value.absent(),
    required int rewardGems,
    this.isCompleted = const Value.absent(),
    this.rewardClaimed = const Value.absent(),
    required int expiresAtMs,
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       actionType = Value(actionType),
       targetAmount = Value(targetAmount),
       rewardGems = Value(rewardGems),
       expiresAtMs = Value(expiresAtMs),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<CachedQuest> custom({
    Expression<String>? id,
    Expression<String>? userId,
    Expression<String>? actionType,
    Expression<int>? targetAmount,
    Expression<int>? currentAmount,
    Expression<int>? rewardGems,
    Expression<int>? isCompleted,
    Expression<int>? rewardClaimed,
    Expression<int>? expiresAtMs,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (actionType != null) 'action_type': actionType,
      if (targetAmount != null) 'target_amount': targetAmount,
      if (currentAmount != null) 'current_amount': currentAmount,
      if (rewardGems != null) 'reward_gems': rewardGems,
      if (isCompleted != null) 'is_completed': isCompleted,
      if (rewardClaimed != null) 'reward_claimed': rewardClaimed,
      if (expiresAtMs != null) 'expires_at_ms': expiresAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedQuestsCompanion copyWith({
    Value<String?>? id,
    Value<String>? userId,
    Value<String>? actionType,
    Value<int>? targetAmount,
    Value<int>? currentAmount,
    Value<int>? rewardGems,
    Value<int>? isCompleted,
    Value<int>? rewardClaimed,
    Value<int>? expiresAtMs,
    Value<int>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return CachedQuestsCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      actionType: actionType ?? this.actionType,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      rewardGems: rewardGems ?? this.rewardGems,
      isCompleted: isCompleted ?? this.isCompleted,
      rewardClaimed: rewardClaimed ?? this.rewardClaimed,
      expiresAtMs: expiresAtMs ?? this.expiresAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (actionType.present) {
      map['action_type'] = Variable<String>(actionType.value);
    }
    if (targetAmount.present) {
      map['target_amount'] = Variable<int>(targetAmount.value);
    }
    if (currentAmount.present) {
      map['current_amount'] = Variable<int>(currentAmount.value);
    }
    if (rewardGems.present) {
      map['reward_gems'] = Variable<int>(rewardGems.value);
    }
    if (isCompleted.present) {
      map['is_completed'] = Variable<int>(isCompleted.value);
    }
    if (rewardClaimed.present) {
      map['reward_claimed'] = Variable<int>(rewardClaimed.value);
    }
    if (expiresAtMs.present) {
      map['expires_at_ms'] = Variable<int>(expiresAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedQuestsCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('actionType: $actionType, ')
          ..write('targetAmount: $targetAmount, ')
          ..write('currentAmount: $currentAmount, ')
          ..write('rewardGems: $rewardGems, ')
          ..write('isCompleted: $isCompleted, ')
          ..write('rewardClaimed: $rewardClaimed, ')
          ..write('expiresAtMs: $expiresAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class CachedLeagueSnapshot extends Table
    with TableInfo<CachedLeagueSnapshot, CachedLeagueSnapshotData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  CachedLeagueSnapshot(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _leagueIdMeta = const VerificationMeta(
    'leagueId',
  );
  late final GeneratedColumn<String> leagueId = GeneratedColumn<String>(
    'league_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _tierMeta = const VerificationMeta('tier');
  late final GeneratedColumn<String> tier = GeneratedColumn<String>(
    'tier',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (tier IN (\'bronze\', \'silver\', \'gold\', \'sapphire\', \'ruby\', \'emerald\', \'amethyst\', \'pearl\', \'obsidian\', \'diamond\'))',
  );
  static const VerificationMeta _weeklyXpMeta = const VerificationMeta(
    'weeklyXp',
  );
  late final GeneratedColumn<int> weeklyXp = GeneratedColumn<int>(
    'weekly_xp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (weekly_xp >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _rankMeta = const VerificationMeta('rank');
  late final GeneratedColumn<int> rank = GeneratedColumn<int>(
    'rank',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (rank BETWEEN 1 AND 30)',
  );
  static const VerificationMeta _zoneMeta = const VerificationMeta('zone');
  late final GeneratedColumn<String> zone = GeneratedColumn<String>(
    'zone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL CHECK (zone IN (\'promotion\', \'safe\', \'relegation\'))',
  );
  static const VerificationMeta _promotionXpThresholdMeta =
      const VerificationMeta('promotionXpThreshold');
  late final GeneratedColumn<int> promotionXpThreshold = GeneratedColumn<int>(
    'promotion_xp_threshold',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (promotion_xp_threshold >= 0)',
  );
  static const VerificationMeta _relegationXpThresholdMeta =
      const VerificationMeta('relegationXpThreshold');
  late final GeneratedColumn<int> relegationXpThreshold = GeneratedColumn<int>(
    'relegation_xp_threshold',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (relegation_xp_threshold >= 0)',
  );
  static const VerificationMeta _cycleEndsAtMsMeta = const VerificationMeta(
    'cycleEndsAtMs',
  );
  late final GeneratedColumn<int> cycleEndsAtMs = GeneratedColumn<int>(
    'cycle_ends_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _lastActivityAtMsMeta = const VerificationMeta(
    'lastActivityAtMs',
  );
  late final GeneratedColumn<int> lastActivityAtMs = GeneratedColumn<int>(
    'last_activity_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _fetchedAtMsMeta = const VerificationMeta(
    'fetchedAtMs',
  );
  late final GeneratedColumn<int> fetchedAtMs = GeneratedColumn<int>(
    'fetched_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    leagueId,
    userId,
    displayName,
    tier,
    weeklyXp,
    rank,
    zone,
    promotionXpThreshold,
    relegationXpThreshold,
    cycleEndsAtMs,
    lastActivityAtMs,
    fetchedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_league_snapshot';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedLeagueSnapshotData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('league_id')) {
      context.handle(
        _leagueIdMeta,
        leagueId.isAcceptableOrUnknown(data['league_id']!, _leagueIdMeta),
      );
    } else if (isInserting) {
      context.missing(_leagueIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('tier')) {
      context.handle(
        _tierMeta,
        tier.isAcceptableOrUnknown(data['tier']!, _tierMeta),
      );
    } else if (isInserting) {
      context.missing(_tierMeta);
    }
    if (data.containsKey('weekly_xp')) {
      context.handle(
        _weeklyXpMeta,
        weeklyXp.isAcceptableOrUnknown(data['weekly_xp']!, _weeklyXpMeta),
      );
    }
    if (data.containsKey('rank')) {
      context.handle(
        _rankMeta,
        rank.isAcceptableOrUnknown(data['rank']!, _rankMeta),
      );
    } else if (isInserting) {
      context.missing(_rankMeta);
    }
    if (data.containsKey('zone')) {
      context.handle(
        _zoneMeta,
        zone.isAcceptableOrUnknown(data['zone']!, _zoneMeta),
      );
    } else if (isInserting) {
      context.missing(_zoneMeta);
    }
    if (data.containsKey('promotion_xp_threshold')) {
      context.handle(
        _promotionXpThresholdMeta,
        promotionXpThreshold.isAcceptableOrUnknown(
          data['promotion_xp_threshold']!,
          _promotionXpThresholdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_promotionXpThresholdMeta);
    }
    if (data.containsKey('relegation_xp_threshold')) {
      context.handle(
        _relegationXpThresholdMeta,
        relegationXpThreshold.isAcceptableOrUnknown(
          data['relegation_xp_threshold']!,
          _relegationXpThresholdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_relegationXpThresholdMeta);
    }
    if (data.containsKey('cycle_ends_at_ms')) {
      context.handle(
        _cycleEndsAtMsMeta,
        cycleEndsAtMs.isAcceptableOrUnknown(
          data['cycle_ends_at_ms']!,
          _cycleEndsAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cycleEndsAtMsMeta);
    }
    if (data.containsKey('last_activity_at_ms')) {
      context.handle(
        _lastActivityAtMsMeta,
        lastActivityAtMs.isAcceptableOrUnknown(
          data['last_activity_at_ms']!,
          _lastActivityAtMsMeta,
        ),
      );
    }
    if (data.containsKey('fetched_at_ms')) {
      context.handle(
        _fetchedAtMsMeta,
        fetchedAtMs.isAcceptableOrUnknown(
          data['fetched_at_ms']!,
          _fetchedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {leagueId, userId};
  @override
  CachedLeagueSnapshotData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedLeagueSnapshotData(
      leagueId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}league_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      tier: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tier'],
      )!,
      weeklyXp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}weekly_xp'],
      )!,
      rank: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rank'],
      )!,
      zone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}zone'],
      )!,
      promotionXpThreshold: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}promotion_xp_threshold'],
      )!,
      relegationXpThreshold: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}relegation_xp_threshold'],
      )!,
      cycleEndsAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cycle_ends_at_ms'],
      )!,
      lastActivityAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_activity_at_ms'],
      ),
      fetchedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fetched_at_ms'],
      )!,
    );
  }

  @override
  CachedLeagueSnapshot createAlias(String alias) {
    return CachedLeagueSnapshot(attachedDatabase, alias);
  }

  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY (league_id, user_id)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class CachedLeagueSnapshotData extends DataClass
    implements Insertable<CachedLeagueSnapshotData> {
  final String leagueId;
  final String userId;
  final String displayName;
  final String tier;
  final int weeklyXp;
  final int rank;
  final String zone;
  final int promotionXpThreshold;
  final int relegationXpThreshold;
  final int cycleEndsAtMs;
  final int? lastActivityAtMs;
  final int fetchedAtMs;
  const CachedLeagueSnapshotData({
    required this.leagueId,
    required this.userId,
    required this.displayName,
    required this.tier,
    required this.weeklyXp,
    required this.rank,
    required this.zone,
    required this.promotionXpThreshold,
    required this.relegationXpThreshold,
    required this.cycleEndsAtMs,
    this.lastActivityAtMs,
    required this.fetchedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['league_id'] = Variable<String>(leagueId);
    map['user_id'] = Variable<String>(userId);
    map['display_name'] = Variable<String>(displayName);
    map['tier'] = Variable<String>(tier);
    map['weekly_xp'] = Variable<int>(weeklyXp);
    map['rank'] = Variable<int>(rank);
    map['zone'] = Variable<String>(zone);
    map['promotion_xp_threshold'] = Variable<int>(promotionXpThreshold);
    map['relegation_xp_threshold'] = Variable<int>(relegationXpThreshold);
    map['cycle_ends_at_ms'] = Variable<int>(cycleEndsAtMs);
    if (!nullToAbsent || lastActivityAtMs != null) {
      map['last_activity_at_ms'] = Variable<int>(lastActivityAtMs);
    }
    map['fetched_at_ms'] = Variable<int>(fetchedAtMs);
    return map;
  }

  CachedLeagueSnapshotCompanion toCompanion(bool nullToAbsent) {
    return CachedLeagueSnapshotCompanion(
      leagueId: Value(leagueId),
      userId: Value(userId),
      displayName: Value(displayName),
      tier: Value(tier),
      weeklyXp: Value(weeklyXp),
      rank: Value(rank),
      zone: Value(zone),
      promotionXpThreshold: Value(promotionXpThreshold),
      relegationXpThreshold: Value(relegationXpThreshold),
      cycleEndsAtMs: Value(cycleEndsAtMs),
      lastActivityAtMs: lastActivityAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastActivityAtMs),
      fetchedAtMs: Value(fetchedAtMs),
    );
  }

  factory CachedLeagueSnapshotData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedLeagueSnapshotData(
      leagueId: serializer.fromJson<String>(json['league_id']),
      userId: serializer.fromJson<String>(json['user_id']),
      displayName: serializer.fromJson<String>(json['display_name']),
      tier: serializer.fromJson<String>(json['tier']),
      weeklyXp: serializer.fromJson<int>(json['weekly_xp']),
      rank: serializer.fromJson<int>(json['rank']),
      zone: serializer.fromJson<String>(json['zone']),
      promotionXpThreshold: serializer.fromJson<int>(
        json['promotion_xp_threshold'],
      ),
      relegationXpThreshold: serializer.fromJson<int>(
        json['relegation_xp_threshold'],
      ),
      cycleEndsAtMs: serializer.fromJson<int>(json['cycle_ends_at_ms']),
      lastActivityAtMs: serializer.fromJson<int?>(json['last_activity_at_ms']),
      fetchedAtMs: serializer.fromJson<int>(json['fetched_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'league_id': serializer.toJson<String>(leagueId),
      'user_id': serializer.toJson<String>(userId),
      'display_name': serializer.toJson<String>(displayName),
      'tier': serializer.toJson<String>(tier),
      'weekly_xp': serializer.toJson<int>(weeklyXp),
      'rank': serializer.toJson<int>(rank),
      'zone': serializer.toJson<String>(zone),
      'promotion_xp_threshold': serializer.toJson<int>(promotionXpThreshold),
      'relegation_xp_threshold': serializer.toJson<int>(relegationXpThreshold),
      'cycle_ends_at_ms': serializer.toJson<int>(cycleEndsAtMs),
      'last_activity_at_ms': serializer.toJson<int?>(lastActivityAtMs),
      'fetched_at_ms': serializer.toJson<int>(fetchedAtMs),
    };
  }

  CachedLeagueSnapshotData copyWith({
    String? leagueId,
    String? userId,
    String? displayName,
    String? tier,
    int? weeklyXp,
    int? rank,
    String? zone,
    int? promotionXpThreshold,
    int? relegationXpThreshold,
    int? cycleEndsAtMs,
    Value<int?> lastActivityAtMs = const Value.absent(),
    int? fetchedAtMs,
  }) => CachedLeagueSnapshotData(
    leagueId: leagueId ?? this.leagueId,
    userId: userId ?? this.userId,
    displayName: displayName ?? this.displayName,
    tier: tier ?? this.tier,
    weeklyXp: weeklyXp ?? this.weeklyXp,
    rank: rank ?? this.rank,
    zone: zone ?? this.zone,
    promotionXpThreshold: promotionXpThreshold ?? this.promotionXpThreshold,
    relegationXpThreshold: relegationXpThreshold ?? this.relegationXpThreshold,
    cycleEndsAtMs: cycleEndsAtMs ?? this.cycleEndsAtMs,
    lastActivityAtMs: lastActivityAtMs.present
        ? lastActivityAtMs.value
        : this.lastActivityAtMs,
    fetchedAtMs: fetchedAtMs ?? this.fetchedAtMs,
  );
  CachedLeagueSnapshotData copyWithCompanion(
    CachedLeagueSnapshotCompanion data,
  ) {
    return CachedLeagueSnapshotData(
      leagueId: data.leagueId.present ? data.leagueId.value : this.leagueId,
      userId: data.userId.present ? data.userId.value : this.userId,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      tier: data.tier.present ? data.tier.value : this.tier,
      weeklyXp: data.weeklyXp.present ? data.weeklyXp.value : this.weeklyXp,
      rank: data.rank.present ? data.rank.value : this.rank,
      zone: data.zone.present ? data.zone.value : this.zone,
      promotionXpThreshold: data.promotionXpThreshold.present
          ? data.promotionXpThreshold.value
          : this.promotionXpThreshold,
      relegationXpThreshold: data.relegationXpThreshold.present
          ? data.relegationXpThreshold.value
          : this.relegationXpThreshold,
      cycleEndsAtMs: data.cycleEndsAtMs.present
          ? data.cycleEndsAtMs.value
          : this.cycleEndsAtMs,
      lastActivityAtMs: data.lastActivityAtMs.present
          ? data.lastActivityAtMs.value
          : this.lastActivityAtMs,
      fetchedAtMs: data.fetchedAtMs.present
          ? data.fetchedAtMs.value
          : this.fetchedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedLeagueSnapshotData(')
          ..write('leagueId: $leagueId, ')
          ..write('userId: $userId, ')
          ..write('displayName: $displayName, ')
          ..write('tier: $tier, ')
          ..write('weeklyXp: $weeklyXp, ')
          ..write('rank: $rank, ')
          ..write('zone: $zone, ')
          ..write('promotionXpThreshold: $promotionXpThreshold, ')
          ..write('relegationXpThreshold: $relegationXpThreshold, ')
          ..write('cycleEndsAtMs: $cycleEndsAtMs, ')
          ..write('lastActivityAtMs: $lastActivityAtMs, ')
          ..write('fetchedAtMs: $fetchedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    leagueId,
    userId,
    displayName,
    tier,
    weeklyXp,
    rank,
    zone,
    promotionXpThreshold,
    relegationXpThreshold,
    cycleEndsAtMs,
    lastActivityAtMs,
    fetchedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedLeagueSnapshotData &&
          other.leagueId == this.leagueId &&
          other.userId == this.userId &&
          other.displayName == this.displayName &&
          other.tier == this.tier &&
          other.weeklyXp == this.weeklyXp &&
          other.rank == this.rank &&
          other.zone == this.zone &&
          other.promotionXpThreshold == this.promotionXpThreshold &&
          other.relegationXpThreshold == this.relegationXpThreshold &&
          other.cycleEndsAtMs == this.cycleEndsAtMs &&
          other.lastActivityAtMs == this.lastActivityAtMs &&
          other.fetchedAtMs == this.fetchedAtMs);
}

class CachedLeagueSnapshotCompanion
    extends UpdateCompanion<CachedLeagueSnapshotData> {
  final Value<String> leagueId;
  final Value<String> userId;
  final Value<String> displayName;
  final Value<String> tier;
  final Value<int> weeklyXp;
  final Value<int> rank;
  final Value<String> zone;
  final Value<int> promotionXpThreshold;
  final Value<int> relegationXpThreshold;
  final Value<int> cycleEndsAtMs;
  final Value<int?> lastActivityAtMs;
  final Value<int> fetchedAtMs;
  final Value<int> rowid;
  const CachedLeagueSnapshotCompanion({
    this.leagueId = const Value.absent(),
    this.userId = const Value.absent(),
    this.displayName = const Value.absent(),
    this.tier = const Value.absent(),
    this.weeklyXp = const Value.absent(),
    this.rank = const Value.absent(),
    this.zone = const Value.absent(),
    this.promotionXpThreshold = const Value.absent(),
    this.relegationXpThreshold = const Value.absent(),
    this.cycleEndsAtMs = const Value.absent(),
    this.lastActivityAtMs = const Value.absent(),
    this.fetchedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedLeagueSnapshotCompanion.insert({
    required String leagueId,
    required String userId,
    required String displayName,
    required String tier,
    this.weeklyXp = const Value.absent(),
    required int rank,
    required String zone,
    required int promotionXpThreshold,
    required int relegationXpThreshold,
    required int cycleEndsAtMs,
    this.lastActivityAtMs = const Value.absent(),
    required int fetchedAtMs,
    this.rowid = const Value.absent(),
  }) : leagueId = Value(leagueId),
       userId = Value(userId),
       displayName = Value(displayName),
       tier = Value(tier),
       rank = Value(rank),
       zone = Value(zone),
       promotionXpThreshold = Value(promotionXpThreshold),
       relegationXpThreshold = Value(relegationXpThreshold),
       cycleEndsAtMs = Value(cycleEndsAtMs),
       fetchedAtMs = Value(fetchedAtMs);
  static Insertable<CachedLeagueSnapshotData> custom({
    Expression<String>? leagueId,
    Expression<String>? userId,
    Expression<String>? displayName,
    Expression<String>? tier,
    Expression<int>? weeklyXp,
    Expression<int>? rank,
    Expression<String>? zone,
    Expression<int>? promotionXpThreshold,
    Expression<int>? relegationXpThreshold,
    Expression<int>? cycleEndsAtMs,
    Expression<int>? lastActivityAtMs,
    Expression<int>? fetchedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (leagueId != null) 'league_id': leagueId,
      if (userId != null) 'user_id': userId,
      if (displayName != null) 'display_name': displayName,
      if (tier != null) 'tier': tier,
      if (weeklyXp != null) 'weekly_xp': weeklyXp,
      if (rank != null) 'rank': rank,
      if (zone != null) 'zone': zone,
      if (promotionXpThreshold != null)
        'promotion_xp_threshold': promotionXpThreshold,
      if (relegationXpThreshold != null)
        'relegation_xp_threshold': relegationXpThreshold,
      if (cycleEndsAtMs != null) 'cycle_ends_at_ms': cycleEndsAtMs,
      if (lastActivityAtMs != null) 'last_activity_at_ms': lastActivityAtMs,
      if (fetchedAtMs != null) 'fetched_at_ms': fetchedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedLeagueSnapshotCompanion copyWith({
    Value<String>? leagueId,
    Value<String>? userId,
    Value<String>? displayName,
    Value<String>? tier,
    Value<int>? weeklyXp,
    Value<int>? rank,
    Value<String>? zone,
    Value<int>? promotionXpThreshold,
    Value<int>? relegationXpThreshold,
    Value<int>? cycleEndsAtMs,
    Value<int?>? lastActivityAtMs,
    Value<int>? fetchedAtMs,
    Value<int>? rowid,
  }) {
    return CachedLeagueSnapshotCompanion(
      leagueId: leagueId ?? this.leagueId,
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      tier: tier ?? this.tier,
      weeklyXp: weeklyXp ?? this.weeklyXp,
      rank: rank ?? this.rank,
      zone: zone ?? this.zone,
      promotionXpThreshold: promotionXpThreshold ?? this.promotionXpThreshold,
      relegationXpThreshold:
          relegationXpThreshold ?? this.relegationXpThreshold,
      cycleEndsAtMs: cycleEndsAtMs ?? this.cycleEndsAtMs,
      lastActivityAtMs: lastActivityAtMs ?? this.lastActivityAtMs,
      fetchedAtMs: fetchedAtMs ?? this.fetchedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (leagueId.present) {
      map['league_id'] = Variable<String>(leagueId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (tier.present) {
      map['tier'] = Variable<String>(tier.value);
    }
    if (weeklyXp.present) {
      map['weekly_xp'] = Variable<int>(weeklyXp.value);
    }
    if (rank.present) {
      map['rank'] = Variable<int>(rank.value);
    }
    if (zone.present) {
      map['zone'] = Variable<String>(zone.value);
    }
    if (promotionXpThreshold.present) {
      map['promotion_xp_threshold'] = Variable<int>(promotionXpThreshold.value);
    }
    if (relegationXpThreshold.present) {
      map['relegation_xp_threshold'] = Variable<int>(
        relegationXpThreshold.value,
      );
    }
    if (cycleEndsAtMs.present) {
      map['cycle_ends_at_ms'] = Variable<int>(cycleEndsAtMs.value);
    }
    if (lastActivityAtMs.present) {
      map['last_activity_at_ms'] = Variable<int>(lastActivityAtMs.value);
    }
    if (fetchedAtMs.present) {
      map['fetched_at_ms'] = Variable<int>(fetchedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedLeagueSnapshotCompanion(')
          ..write('leagueId: $leagueId, ')
          ..write('userId: $userId, ')
          ..write('displayName: $displayName, ')
          ..write('tier: $tier, ')
          ..write('weeklyXp: $weeklyXp, ')
          ..write('rank: $rank, ')
          ..write('zone: $zone, ')
          ..write('promotionXpThreshold: $promotionXpThreshold, ')
          ..write('relegationXpThreshold: $relegationXpThreshold, ')
          ..write('cycleEndsAtMs: $cycleEndsAtMs, ')
          ..write('lastActivityAtMs: $lastActivityAtMs, ')
          ..write('fetchedAtMs: $fetchedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalCrdtCounters extends Table
    with TableInfo<LocalCrdtCounters, LocalCrdtCounter> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalCrdtCounters(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY',
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES local_user_profile(user_id) ON DELETE CASCADE',
  );
  static const VerificationMeta _xpDeltaPendingMeta = const VerificationMeta(
    'xpDeltaPending',
  );
  late final GeneratedColumn<int> xpDeltaPending = GeneratedColumn<int>(
    'xp_delta_pending',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (xp_delta_pending >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _gemsDeltaPendingMeta = const VerificationMeta(
    'gemsDeltaPending',
  );
  late final GeneratedColumn<int> gemsDeltaPending = GeneratedColumn<int>(
    'gems_delta_pending',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (gems_delta_pending >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    deviceId,
    userId,
    xpDeltaPending,
    gemsDeltaPending,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_crdt_counters';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalCrdtCounter> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('xp_delta_pending')) {
      context.handle(
        _xpDeltaPendingMeta,
        xpDeltaPending.isAcceptableOrUnknown(
          data['xp_delta_pending']!,
          _xpDeltaPendingMeta,
        ),
      );
    }
    if (data.containsKey('gems_delta_pending')) {
      context.handle(
        _gemsDeltaPendingMeta,
        gemsDeltaPending.isAcceptableOrUnknown(
          data['gems_delta_pending']!,
          _gemsDeltaPendingMeta,
        ),
      );
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {deviceId};
  @override
  LocalCrdtCounter map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalCrdtCounter(
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      ),
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      xpDeltaPending: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}xp_delta_pending'],
      )!,
      gemsDeltaPending: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}gems_delta_pending'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  LocalCrdtCounters createAlias(String alias) {
    return LocalCrdtCounters(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class LocalCrdtCounter extends DataClass
    implements Insertable<LocalCrdtCounter> {
  final String? deviceId;
  final String userId;
  final int xpDeltaPending;
  final int gemsDeltaPending;
  final int updatedAtMs;
  const LocalCrdtCounter({
    this.deviceId,
    required this.userId,
    required this.xpDeltaPending,
    required this.gemsDeltaPending,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (!nullToAbsent || deviceId != null) {
      map['device_id'] = Variable<String>(deviceId);
    }
    map['user_id'] = Variable<String>(userId);
    map['xp_delta_pending'] = Variable<int>(xpDeltaPending);
    map['gems_delta_pending'] = Variable<int>(gemsDeltaPending);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  LocalCrdtCountersCompanion toCompanion(bool nullToAbsent) {
    return LocalCrdtCountersCompanion(
      deviceId: deviceId == null && nullToAbsent
          ? const Value.absent()
          : Value(deviceId),
      userId: Value(userId),
      xpDeltaPending: Value(xpDeltaPending),
      gemsDeltaPending: Value(gemsDeltaPending),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory LocalCrdtCounter.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalCrdtCounter(
      deviceId: serializer.fromJson<String?>(json['device_id']),
      userId: serializer.fromJson<String>(json['user_id']),
      xpDeltaPending: serializer.fromJson<int>(json['xp_delta_pending']),
      gemsDeltaPending: serializer.fromJson<int>(json['gems_delta_pending']),
      updatedAtMs: serializer.fromJson<int>(json['updated_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'device_id': serializer.toJson<String?>(deviceId),
      'user_id': serializer.toJson<String>(userId),
      'xp_delta_pending': serializer.toJson<int>(xpDeltaPending),
      'gems_delta_pending': serializer.toJson<int>(gemsDeltaPending),
      'updated_at_ms': serializer.toJson<int>(updatedAtMs),
    };
  }

  LocalCrdtCounter copyWith({
    Value<String?> deviceId = const Value.absent(),
    String? userId,
    int? xpDeltaPending,
    int? gemsDeltaPending,
    int? updatedAtMs,
  }) => LocalCrdtCounter(
    deviceId: deviceId.present ? deviceId.value : this.deviceId,
    userId: userId ?? this.userId,
    xpDeltaPending: xpDeltaPending ?? this.xpDeltaPending,
    gemsDeltaPending: gemsDeltaPending ?? this.gemsDeltaPending,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  LocalCrdtCounter copyWithCompanion(LocalCrdtCountersCompanion data) {
    return LocalCrdtCounter(
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      userId: data.userId.present ? data.userId.value : this.userId,
      xpDeltaPending: data.xpDeltaPending.present
          ? data.xpDeltaPending.value
          : this.xpDeltaPending,
      gemsDeltaPending: data.gemsDeltaPending.present
          ? data.gemsDeltaPending.value
          : this.gemsDeltaPending,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalCrdtCounter(')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('xpDeltaPending: $xpDeltaPending, ')
          ..write('gemsDeltaPending: $gemsDeltaPending, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    deviceId,
    userId,
    xpDeltaPending,
    gemsDeltaPending,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalCrdtCounter &&
          other.deviceId == this.deviceId &&
          other.userId == this.userId &&
          other.xpDeltaPending == this.xpDeltaPending &&
          other.gemsDeltaPending == this.gemsDeltaPending &&
          other.updatedAtMs == this.updatedAtMs);
}

class LocalCrdtCountersCompanion extends UpdateCompanion<LocalCrdtCounter> {
  final Value<String?> deviceId;
  final Value<String> userId;
  final Value<int> xpDeltaPending;
  final Value<int> gemsDeltaPending;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const LocalCrdtCountersCompanion({
    this.deviceId = const Value.absent(),
    this.userId = const Value.absent(),
    this.xpDeltaPending = const Value.absent(),
    this.gemsDeltaPending = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalCrdtCountersCompanion.insert({
    this.deviceId = const Value.absent(),
    required String userId,
    this.xpDeltaPending = const Value.absent(),
    this.gemsDeltaPending = const Value.absent(),
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<LocalCrdtCounter> custom({
    Expression<String>? deviceId,
    Expression<String>? userId,
    Expression<int>? xpDeltaPending,
    Expression<int>? gemsDeltaPending,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (deviceId != null) 'device_id': deviceId,
      if (userId != null) 'user_id': userId,
      if (xpDeltaPending != null) 'xp_delta_pending': xpDeltaPending,
      if (gemsDeltaPending != null) 'gems_delta_pending': gemsDeltaPending,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalCrdtCountersCompanion copyWith({
    Value<String?>? deviceId,
    Value<String>? userId,
    Value<int>? xpDeltaPending,
    Value<int>? gemsDeltaPending,
    Value<int>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return LocalCrdtCountersCompanion(
      deviceId: deviceId ?? this.deviceId,
      userId: userId ?? this.userId,
      xpDeltaPending: xpDeltaPending ?? this.xpDeltaPending,
      gemsDeltaPending: gemsDeltaPending ?? this.gemsDeltaPending,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (xpDeltaPending.present) {
      map['xp_delta_pending'] = Variable<int>(xpDeltaPending.value);
    }
    if (gemsDeltaPending.present) {
      map['gems_delta_pending'] = Variable<int>(gemsDeltaPending.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalCrdtCountersCompanion(')
          ..write('deviceId: $deviceId, ')
          ..write('userId: $userId, ')
          ..write('xpDeltaPending: $xpDeltaPending, ')
          ..write('gemsDeltaPending: $gemsDeltaPending, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class OfflineMutationOutbox extends Table
    with TableInfo<OfflineMutationOutbox, OfflineMutationOutboxData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  OfflineMutationOutbox(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _outboxIdMeta = const VerificationMeta(
    'outboxId',
  );
  late final GeneratedColumn<int> outboxId = GeneratedColumn<int>(
    'outbox_id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT',
  );
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta(
    'idempotencyKey',
  );
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _operationTypeMeta = const VerificationMeta(
    'operationType',
  );
  late final GeneratedColumn<String> operationType = GeneratedColumn<String>(
    'operation_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (operation_type IN (\'vocab_create\', \'vocab_review\', \'grammar_mastery_update\', \'crdt_sync\', \'shop_heart_refill\', \'shop_streak_freeze\', \'account_delete\', \'profile_update\', \'quest_claim\'))',
  );
  static const VerificationMeta _httpMethodMeta = const VerificationMeta(
    'httpMethod',
  );
  late final GeneratedColumn<String> httpMethod = GeneratedColumn<String>(
    'http_method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (http_method IN (\'POST\', \'PUT\', \'PATCH\', \'DELETE\'))',
  );
  static const VerificationMeta _endpointPathMeta = const VerificationMeta(
    'endpointPath',
  );
  late final GeneratedColumn<String> endpointPath = GeneratedColumn<String>(
    'endpoint_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _retryCountMeta = const VerificationMeta(
    'retryCount',
  );
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
    'retry_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (retry_count >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _maxRetriesMeta = const VerificationMeta(
    'maxRetries',
  );
  late final GeneratedColumn<int> maxRetries = GeneratedColumn<int>(
    'max_retries',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 8 CHECK (max_retries > 0)',
    defaultValue: const CustomExpression('8'),
  );
  static const VerificationMeta _nextRetryAtMsMeta = const VerificationMeta(
    'nextRetryAtMs',
  );
  late final GeneratedColumn<int> nextRetryAtMs = GeneratedColumn<int>(
    'next_retry_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'pending\' CHECK (status IN (\'pending\', \'in_flight\', \'failed_permanent\'))',
    defaultValue: const CustomExpression('\'pending\''),
  );
  static const VerificationMeta _lastErrorCodeMeta = const VerificationMeta(
    'lastErrorCode',
  );
  late final GeneratedColumn<String> lastErrorCode = GeneratedColumn<String>(
    'last_error_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    outboxId,
    idempotencyKey,
    operationType,
    httpMethod,
    endpointPath,
    payloadJson,
    createdAtMs,
    retryCount,
    maxRetries,
    nextRetryAtMs,
    status,
    lastErrorCode,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'offline_mutation_outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OfflineMutationOutboxData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('outbox_id')) {
      context.handle(
        _outboxIdMeta,
        outboxId.isAcceptableOrUnknown(data['outbox_id']!, _outboxIdMeta),
      );
    }
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(
          data['idempotency_key']!,
          _idempotencyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idempotencyKeyMeta);
    }
    if (data.containsKey('operation_type')) {
      context.handle(
        _operationTypeMeta,
        operationType.isAcceptableOrUnknown(
          data['operation_type']!,
          _operationTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationTypeMeta);
    }
    if (data.containsKey('http_method')) {
      context.handle(
        _httpMethodMeta,
        httpMethod.isAcceptableOrUnknown(data['http_method']!, _httpMethodMeta),
      );
    } else if (isInserting) {
      context.missing(_httpMethodMeta);
    }
    if (data.containsKey('endpoint_path')) {
      context.handle(
        _endpointPathMeta,
        endpointPath.isAcceptableOrUnknown(
          data['endpoint_path']!,
          _endpointPathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_endpointPathMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('retry_count')) {
      context.handle(
        _retryCountMeta,
        retryCount.isAcceptableOrUnknown(data['retry_count']!, _retryCountMeta),
      );
    }
    if (data.containsKey('max_retries')) {
      context.handle(
        _maxRetriesMeta,
        maxRetries.isAcceptableOrUnknown(data['max_retries']!, _maxRetriesMeta),
      );
    }
    if (data.containsKey('next_retry_at_ms')) {
      context.handle(
        _nextRetryAtMsMeta,
        nextRetryAtMs.isAcceptableOrUnknown(
          data['next_retry_at_ms']!,
          _nextRetryAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nextRetryAtMsMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('last_error_code')) {
      context.handle(
        _lastErrorCodeMeta,
        lastErrorCode.isAcceptableOrUnknown(
          data['last_error_code']!,
          _lastErrorCodeMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {outboxId};
  @override
  OfflineMutationOutboxData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OfflineMutationOutboxData(
      outboxId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}outbox_id'],
      )!,
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      operationType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_type'],
      )!,
      httpMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}http_method'],
      )!,
      endpointPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}endpoint_path'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      retryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_count'],
      )!,
      maxRetries: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_retries'],
      )!,
      nextRetryAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_retry_at_ms'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      lastErrorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error_code'],
      ),
    );
  }

  @override
  OfflineMutationOutbox createAlias(String alias) {
    return OfflineMutationOutbox(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class OfflineMutationOutboxData extends DataClass
    implements Insertable<OfflineMutationOutboxData> {
  final int outboxId;
  final String idempotencyKey;
  final String operationType;
  final String httpMethod;
  final String endpointPath;
  final String payloadJson;
  final int createdAtMs;
  final int retryCount;
  final int maxRetries;
  final int nextRetryAtMs;
  final String status;
  final String? lastErrorCode;
  const OfflineMutationOutboxData({
    required this.outboxId,
    required this.idempotencyKey,
    required this.operationType,
    required this.httpMethod,
    required this.endpointPath,
    required this.payloadJson,
    required this.createdAtMs,
    required this.retryCount,
    required this.maxRetries,
    required this.nextRetryAtMs,
    required this.status,
    this.lastErrorCode,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['outbox_id'] = Variable<int>(outboxId);
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    map['operation_type'] = Variable<String>(operationType);
    map['http_method'] = Variable<String>(httpMethod);
    map['endpoint_path'] = Variable<String>(endpointPath);
    map['payload_json'] = Variable<String>(payloadJson);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    map['retry_count'] = Variable<int>(retryCount);
    map['max_retries'] = Variable<int>(maxRetries);
    map['next_retry_at_ms'] = Variable<int>(nextRetryAtMs);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || lastErrorCode != null) {
      map['last_error_code'] = Variable<String>(lastErrorCode);
    }
    return map;
  }

  OfflineMutationOutboxCompanion toCompanion(bool nullToAbsent) {
    return OfflineMutationOutboxCompanion(
      outboxId: Value(outboxId),
      idempotencyKey: Value(idempotencyKey),
      operationType: Value(operationType),
      httpMethod: Value(httpMethod),
      endpointPath: Value(endpointPath),
      payloadJson: Value(payloadJson),
      createdAtMs: Value(createdAtMs),
      retryCount: Value(retryCount),
      maxRetries: Value(maxRetries),
      nextRetryAtMs: Value(nextRetryAtMs),
      status: Value(status),
      lastErrorCode: lastErrorCode == null && nullToAbsent
          ? const Value.absent()
          : Value(lastErrorCode),
    );
  }

  factory OfflineMutationOutboxData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OfflineMutationOutboxData(
      outboxId: serializer.fromJson<int>(json['outbox_id']),
      idempotencyKey: serializer.fromJson<String>(json['idempotency_key']),
      operationType: serializer.fromJson<String>(json['operation_type']),
      httpMethod: serializer.fromJson<String>(json['http_method']),
      endpointPath: serializer.fromJson<String>(json['endpoint_path']),
      payloadJson: serializer.fromJson<String>(json['payload_json']),
      createdAtMs: serializer.fromJson<int>(json['created_at_ms']),
      retryCount: serializer.fromJson<int>(json['retry_count']),
      maxRetries: serializer.fromJson<int>(json['max_retries']),
      nextRetryAtMs: serializer.fromJson<int>(json['next_retry_at_ms']),
      status: serializer.fromJson<String>(json['status']),
      lastErrorCode: serializer.fromJson<String?>(json['last_error_code']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'outbox_id': serializer.toJson<int>(outboxId),
      'idempotency_key': serializer.toJson<String>(idempotencyKey),
      'operation_type': serializer.toJson<String>(operationType),
      'http_method': serializer.toJson<String>(httpMethod),
      'endpoint_path': serializer.toJson<String>(endpointPath),
      'payload_json': serializer.toJson<String>(payloadJson),
      'created_at_ms': serializer.toJson<int>(createdAtMs),
      'retry_count': serializer.toJson<int>(retryCount),
      'max_retries': serializer.toJson<int>(maxRetries),
      'next_retry_at_ms': serializer.toJson<int>(nextRetryAtMs),
      'status': serializer.toJson<String>(status),
      'last_error_code': serializer.toJson<String?>(lastErrorCode),
    };
  }

  OfflineMutationOutboxData copyWith({
    int? outboxId,
    String? idempotencyKey,
    String? operationType,
    String? httpMethod,
    String? endpointPath,
    String? payloadJson,
    int? createdAtMs,
    int? retryCount,
    int? maxRetries,
    int? nextRetryAtMs,
    String? status,
    Value<String?> lastErrorCode = const Value.absent(),
  }) => OfflineMutationOutboxData(
    outboxId: outboxId ?? this.outboxId,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    operationType: operationType ?? this.operationType,
    httpMethod: httpMethod ?? this.httpMethod,
    endpointPath: endpointPath ?? this.endpointPath,
    payloadJson: payloadJson ?? this.payloadJson,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    retryCount: retryCount ?? this.retryCount,
    maxRetries: maxRetries ?? this.maxRetries,
    nextRetryAtMs: nextRetryAtMs ?? this.nextRetryAtMs,
    status: status ?? this.status,
    lastErrorCode: lastErrorCode.present
        ? lastErrorCode.value
        : this.lastErrorCode,
  );
  OfflineMutationOutboxData copyWithCompanion(
    OfflineMutationOutboxCompanion data,
  ) {
    return OfflineMutationOutboxData(
      outboxId: data.outboxId.present ? data.outboxId.value : this.outboxId,
      idempotencyKey: data.idempotencyKey.present
          ? data.idempotencyKey.value
          : this.idempotencyKey,
      operationType: data.operationType.present
          ? data.operationType.value
          : this.operationType,
      httpMethod: data.httpMethod.present
          ? data.httpMethod.value
          : this.httpMethod,
      endpointPath: data.endpointPath.present
          ? data.endpointPath.value
          : this.endpointPath,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      retryCount: data.retryCount.present
          ? data.retryCount.value
          : this.retryCount,
      maxRetries: data.maxRetries.present
          ? data.maxRetries.value
          : this.maxRetries,
      nextRetryAtMs: data.nextRetryAtMs.present
          ? data.nextRetryAtMs.value
          : this.nextRetryAtMs,
      status: data.status.present ? data.status.value : this.status,
      lastErrorCode: data.lastErrorCode.present
          ? data.lastErrorCode.value
          : this.lastErrorCode,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OfflineMutationOutboxData(')
          ..write('outboxId: $outboxId, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('operationType: $operationType, ')
          ..write('httpMethod: $httpMethod, ')
          ..write('endpointPath: $endpointPath, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('retryCount: $retryCount, ')
          ..write('maxRetries: $maxRetries, ')
          ..write('nextRetryAtMs: $nextRetryAtMs, ')
          ..write('status: $status, ')
          ..write('lastErrorCode: $lastErrorCode')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    outboxId,
    idempotencyKey,
    operationType,
    httpMethod,
    endpointPath,
    payloadJson,
    createdAtMs,
    retryCount,
    maxRetries,
    nextRetryAtMs,
    status,
    lastErrorCode,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OfflineMutationOutboxData &&
          other.outboxId == this.outboxId &&
          other.idempotencyKey == this.idempotencyKey &&
          other.operationType == this.operationType &&
          other.httpMethod == this.httpMethod &&
          other.endpointPath == this.endpointPath &&
          other.payloadJson == this.payloadJson &&
          other.createdAtMs == this.createdAtMs &&
          other.retryCount == this.retryCount &&
          other.maxRetries == this.maxRetries &&
          other.nextRetryAtMs == this.nextRetryAtMs &&
          other.status == this.status &&
          other.lastErrorCode == this.lastErrorCode);
}

class OfflineMutationOutboxCompanion
    extends UpdateCompanion<OfflineMutationOutboxData> {
  final Value<int> outboxId;
  final Value<String> idempotencyKey;
  final Value<String> operationType;
  final Value<String> httpMethod;
  final Value<String> endpointPath;
  final Value<String> payloadJson;
  final Value<int> createdAtMs;
  final Value<int> retryCount;
  final Value<int> maxRetries;
  final Value<int> nextRetryAtMs;
  final Value<String> status;
  final Value<String?> lastErrorCode;
  const OfflineMutationOutboxCompanion({
    this.outboxId = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.operationType = const Value.absent(),
    this.httpMethod = const Value.absent(),
    this.endpointPath = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.maxRetries = const Value.absent(),
    this.nextRetryAtMs = const Value.absent(),
    this.status = const Value.absent(),
    this.lastErrorCode = const Value.absent(),
  });
  OfflineMutationOutboxCompanion.insert({
    this.outboxId = const Value.absent(),
    required String idempotencyKey,
    required String operationType,
    required String httpMethod,
    required String endpointPath,
    required String payloadJson,
    required int createdAtMs,
    this.retryCount = const Value.absent(),
    this.maxRetries = const Value.absent(),
    required int nextRetryAtMs,
    this.status = const Value.absent(),
    this.lastErrorCode = const Value.absent(),
  }) : idempotencyKey = Value(idempotencyKey),
       operationType = Value(operationType),
       httpMethod = Value(httpMethod),
       endpointPath = Value(endpointPath),
       payloadJson = Value(payloadJson),
       createdAtMs = Value(createdAtMs),
       nextRetryAtMs = Value(nextRetryAtMs);
  static Insertable<OfflineMutationOutboxData> custom({
    Expression<int>? outboxId,
    Expression<String>? idempotencyKey,
    Expression<String>? operationType,
    Expression<String>? httpMethod,
    Expression<String>? endpointPath,
    Expression<String>? payloadJson,
    Expression<int>? createdAtMs,
    Expression<int>? retryCount,
    Expression<int>? maxRetries,
    Expression<int>? nextRetryAtMs,
    Expression<String>? status,
    Expression<String>? lastErrorCode,
  }) {
    return RawValuesInsertable({
      if (outboxId != null) 'outbox_id': outboxId,
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (operationType != null) 'operation_type': operationType,
      if (httpMethod != null) 'http_method': httpMethod,
      if (endpointPath != null) 'endpoint_path': endpointPath,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (retryCount != null) 'retry_count': retryCount,
      if (maxRetries != null) 'max_retries': maxRetries,
      if (nextRetryAtMs != null) 'next_retry_at_ms': nextRetryAtMs,
      if (status != null) 'status': status,
      if (lastErrorCode != null) 'last_error_code': lastErrorCode,
    });
  }

  OfflineMutationOutboxCompanion copyWith({
    Value<int>? outboxId,
    Value<String>? idempotencyKey,
    Value<String>? operationType,
    Value<String>? httpMethod,
    Value<String>? endpointPath,
    Value<String>? payloadJson,
    Value<int>? createdAtMs,
    Value<int>? retryCount,
    Value<int>? maxRetries,
    Value<int>? nextRetryAtMs,
    Value<String>? status,
    Value<String?>? lastErrorCode,
  }) {
    return OfflineMutationOutboxCompanion(
      outboxId: outboxId ?? this.outboxId,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      operationType: operationType ?? this.operationType,
      httpMethod: httpMethod ?? this.httpMethod,
      endpointPath: endpointPath ?? this.endpointPath,
      payloadJson: payloadJson ?? this.payloadJson,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      retryCount: retryCount ?? this.retryCount,
      maxRetries: maxRetries ?? this.maxRetries,
      nextRetryAtMs: nextRetryAtMs ?? this.nextRetryAtMs,
      status: status ?? this.status,
      lastErrorCode: lastErrorCode ?? this.lastErrorCode,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (outboxId.present) {
      map['outbox_id'] = Variable<int>(outboxId.value);
    }
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (operationType.present) {
      map['operation_type'] = Variable<String>(operationType.value);
    }
    if (httpMethod.present) {
      map['http_method'] = Variable<String>(httpMethod.value);
    }
    if (endpointPath.present) {
      map['endpoint_path'] = Variable<String>(endpointPath.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (maxRetries.present) {
      map['max_retries'] = Variable<int>(maxRetries.value);
    }
    if (nextRetryAtMs.present) {
      map['next_retry_at_ms'] = Variable<int>(nextRetryAtMs.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (lastErrorCode.present) {
      map['last_error_code'] = Variable<String>(lastErrorCode.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OfflineMutationOutboxCompanion(')
          ..write('outboxId: $outboxId, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('operationType: $operationType, ')
          ..write('httpMethod: $httpMethod, ')
          ..write('endpointPath: $endpointPath, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('retryCount: $retryCount, ')
          ..write('maxRetries: $maxRetries, ')
          ..write('nextRetryAtMs: $nextRetryAtMs, ')
          ..write('status: $status, ')
          ..write('lastErrorCode: $lastErrorCode')
          ..write(')'))
        .toString();
  }
}

class CachedPresets extends Table with TableInfo<CachedPresets, CachedPreset> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  CachedPresets(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY',
  );
  static const VerificationMeta _titleRuMeta = const VerificationMeta(
    'titleRu',
  );
  late final GeneratedColumn<String> titleRu = GeneratedColumn<String>(
    'title_ru',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _titleEnMeta = const VerificationMeta(
    'titleEn',
  );
  late final GeneratedColumn<String> titleEn = GeneratedColumn<String>(
    'title_en',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sessionModeMeta = const VerificationMeta(
    'sessionMode',
  );
  late final GeneratedColumn<String> sessionMode = GeneratedColumn<String>(
    'session_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (session_mode IN (\'micro_lesson\', \'interest_preset\', \'long_reading\'))',
  );
  static const VerificationMeta _minCefrLevelMeta = const VerificationMeta(
    'minCefrLevel',
  );
  late final GeneratedColumn<String> minCefrLevel = GeneratedColumn<String>(
    'min_cefr_level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (min_cefr_level IN (\'A1\', \'A2\', \'B1\', \'B2\', \'C1\', \'C2\'))',
  );
  static const VerificationMeta _recommendedForLevelsJsonMeta =
      const VerificationMeta('recommendedForLevelsJson');
  late final GeneratedColumn<String> recommendedForLevelsJson =
      GeneratedColumn<String>(
        'recommended_for_levels_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: 'NOT NULL DEFAULT \'[]\'',
        defaultValue: const CustomExpression('\'[]\''),
      );
  static const VerificationMeta _interestCodesJsonMeta = const VerificationMeta(
    'interestCodesJson',
  );
  late final GeneratedColumn<String> interestCodesJson =
      GeneratedColumn<String>(
        'interest_codes_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: 'NOT NULL DEFAULT \'[]\'',
        defaultValue: const CustomExpression('\'[]\''),
      );
  static const VerificationMeta _targetDurationMinutesMeta =
      const VerificationMeta('targetDurationMinutes');
  late final GeneratedColumn<int> targetDurationMinutes = GeneratedColumn<int>(
    'target_duration_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (target_duration_minutes > 0)',
  );
  static const VerificationMeta _selectionConfigJsonMeta =
      const VerificationMeta('selectionConfigJson');
  late final GeneratedColumn<String> selectionConfigJson =
      GeneratedColumn<String>(
        'selection_config_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: 'NOT NULL DEFAULT \'{}\'',
        defaultValue: const CustomExpression('\'{}\''),
      );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    titleRu,
    titleEn,
    sessionMode,
    minCefrLevel,
    recommendedForLevelsJson,
    interestCodesJson,
    targetDurationMinutes,
    selectionConfigJson,
    updatedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_presets';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedPreset> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title_ru')) {
      context.handle(
        _titleRuMeta,
        titleRu.isAcceptableOrUnknown(data['title_ru']!, _titleRuMeta),
      );
    } else if (isInserting) {
      context.missing(_titleRuMeta);
    }
    if (data.containsKey('title_en')) {
      context.handle(
        _titleEnMeta,
        titleEn.isAcceptableOrUnknown(data['title_en']!, _titleEnMeta),
      );
    } else if (isInserting) {
      context.missing(_titleEnMeta);
    }
    if (data.containsKey('session_mode')) {
      context.handle(
        _sessionModeMeta,
        sessionMode.isAcceptableOrUnknown(
          data['session_mode']!,
          _sessionModeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sessionModeMeta);
    }
    if (data.containsKey('min_cefr_level')) {
      context.handle(
        _minCefrLevelMeta,
        minCefrLevel.isAcceptableOrUnknown(
          data['min_cefr_level']!,
          _minCefrLevelMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_minCefrLevelMeta);
    }
    if (data.containsKey('recommended_for_levels_json')) {
      context.handle(
        _recommendedForLevelsJsonMeta,
        recommendedForLevelsJson.isAcceptableOrUnknown(
          data['recommended_for_levels_json']!,
          _recommendedForLevelsJsonMeta,
        ),
      );
    }
    if (data.containsKey('interest_codes_json')) {
      context.handle(
        _interestCodesJsonMeta,
        interestCodesJson.isAcceptableOrUnknown(
          data['interest_codes_json']!,
          _interestCodesJsonMeta,
        ),
      );
    }
    if (data.containsKey('target_duration_minutes')) {
      context.handle(
        _targetDurationMinutesMeta,
        targetDurationMinutes.isAcceptableOrUnknown(
          data['target_duration_minutes']!,
          _targetDurationMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_targetDurationMinutesMeta);
    }
    if (data.containsKey('selection_config_json')) {
      context.handle(
        _selectionConfigJsonMeta,
        selectionConfigJson.isAcceptableOrUnknown(
          data['selection_config_json']!,
          _selectionConfigJsonMeta,
        ),
      );
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedPreset map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedPreset(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      ),
      titleRu: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_ru'],
      )!,
      titleEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title_en'],
      )!,
      sessionMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_mode'],
      )!,
      minCefrLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}min_cefr_level'],
      )!,
      recommendedForLevelsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recommended_for_levels_json'],
      )!,
      interestCodesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}interest_codes_json'],
      )!,
      targetDurationMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}target_duration_minutes'],
      )!,
      selectionConfigJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}selection_config_json'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
    );
  }

  @override
  CachedPresets createAlias(String alias) {
    return CachedPresets(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class CachedPreset extends DataClass implements Insertable<CachedPreset> {
  final String? id;
  final String titleRu;
  final String titleEn;
  final String sessionMode;
  final String minCefrLevel;
  final String recommendedForLevelsJson;
  final String interestCodesJson;
  final int targetDurationMinutes;
  final String selectionConfigJson;
  final int updatedAtMs;
  const CachedPreset({
    this.id,
    required this.titleRu,
    required this.titleEn,
    required this.sessionMode,
    required this.minCefrLevel,
    required this.recommendedForLevelsJson,
    required this.interestCodesJson,
    required this.targetDurationMinutes,
    required this.selectionConfigJson,
    required this.updatedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (!nullToAbsent || id != null) {
      map['id'] = Variable<String>(id);
    }
    map['title_ru'] = Variable<String>(titleRu);
    map['title_en'] = Variable<String>(titleEn);
    map['session_mode'] = Variable<String>(sessionMode);
    map['min_cefr_level'] = Variable<String>(minCefrLevel);
    map['recommended_for_levels_json'] = Variable<String>(
      recommendedForLevelsJson,
    );
    map['interest_codes_json'] = Variable<String>(interestCodesJson);
    map['target_duration_minutes'] = Variable<int>(targetDurationMinutes);
    map['selection_config_json'] = Variable<String>(selectionConfigJson);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    return map;
  }

  CachedPresetsCompanion toCompanion(bool nullToAbsent) {
    return CachedPresetsCompanion(
      id: id == null && nullToAbsent ? const Value.absent() : Value(id),
      titleRu: Value(titleRu),
      titleEn: Value(titleEn),
      sessionMode: Value(sessionMode),
      minCefrLevel: Value(minCefrLevel),
      recommendedForLevelsJson: Value(recommendedForLevelsJson),
      interestCodesJson: Value(interestCodesJson),
      targetDurationMinutes: Value(targetDurationMinutes),
      selectionConfigJson: Value(selectionConfigJson),
      updatedAtMs: Value(updatedAtMs),
    );
  }

  factory CachedPreset.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedPreset(
      id: serializer.fromJson<String?>(json['id']),
      titleRu: serializer.fromJson<String>(json['title_ru']),
      titleEn: serializer.fromJson<String>(json['title_en']),
      sessionMode: serializer.fromJson<String>(json['session_mode']),
      minCefrLevel: serializer.fromJson<String>(json['min_cefr_level']),
      recommendedForLevelsJson: serializer.fromJson<String>(
        json['recommended_for_levels_json'],
      ),
      interestCodesJson: serializer.fromJson<String>(
        json['interest_codes_json'],
      ),
      targetDurationMinutes: serializer.fromJson<int>(
        json['target_duration_minutes'],
      ),
      selectionConfigJson: serializer.fromJson<String>(
        json['selection_config_json'],
      ),
      updatedAtMs: serializer.fromJson<int>(json['updated_at_ms']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String?>(id),
      'title_ru': serializer.toJson<String>(titleRu),
      'title_en': serializer.toJson<String>(titleEn),
      'session_mode': serializer.toJson<String>(sessionMode),
      'min_cefr_level': serializer.toJson<String>(minCefrLevel),
      'recommended_for_levels_json': serializer.toJson<String>(
        recommendedForLevelsJson,
      ),
      'interest_codes_json': serializer.toJson<String>(interestCodesJson),
      'target_duration_minutes': serializer.toJson<int>(targetDurationMinutes),
      'selection_config_json': serializer.toJson<String>(selectionConfigJson),
      'updated_at_ms': serializer.toJson<int>(updatedAtMs),
    };
  }

  CachedPreset copyWith({
    Value<String?> id = const Value.absent(),
    String? titleRu,
    String? titleEn,
    String? sessionMode,
    String? minCefrLevel,
    String? recommendedForLevelsJson,
    String? interestCodesJson,
    int? targetDurationMinutes,
    String? selectionConfigJson,
    int? updatedAtMs,
  }) => CachedPreset(
    id: id.present ? id.value : this.id,
    titleRu: titleRu ?? this.titleRu,
    titleEn: titleEn ?? this.titleEn,
    sessionMode: sessionMode ?? this.sessionMode,
    minCefrLevel: minCefrLevel ?? this.minCefrLevel,
    recommendedForLevelsJson:
        recommendedForLevelsJson ?? this.recommendedForLevelsJson,
    interestCodesJson: interestCodesJson ?? this.interestCodesJson,
    targetDurationMinutes: targetDurationMinutes ?? this.targetDurationMinutes,
    selectionConfigJson: selectionConfigJson ?? this.selectionConfigJson,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
  );
  CachedPreset copyWithCompanion(CachedPresetsCompanion data) {
    return CachedPreset(
      id: data.id.present ? data.id.value : this.id,
      titleRu: data.titleRu.present ? data.titleRu.value : this.titleRu,
      titleEn: data.titleEn.present ? data.titleEn.value : this.titleEn,
      sessionMode: data.sessionMode.present
          ? data.sessionMode.value
          : this.sessionMode,
      minCefrLevel: data.minCefrLevel.present
          ? data.minCefrLevel.value
          : this.minCefrLevel,
      recommendedForLevelsJson: data.recommendedForLevelsJson.present
          ? data.recommendedForLevelsJson.value
          : this.recommendedForLevelsJson,
      interestCodesJson: data.interestCodesJson.present
          ? data.interestCodesJson.value
          : this.interestCodesJson,
      targetDurationMinutes: data.targetDurationMinutes.present
          ? data.targetDurationMinutes.value
          : this.targetDurationMinutes,
      selectionConfigJson: data.selectionConfigJson.present
          ? data.selectionConfigJson.value
          : this.selectionConfigJson,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedPreset(')
          ..write('id: $id, ')
          ..write('titleRu: $titleRu, ')
          ..write('titleEn: $titleEn, ')
          ..write('sessionMode: $sessionMode, ')
          ..write('minCefrLevel: $minCefrLevel, ')
          ..write('recommendedForLevelsJson: $recommendedForLevelsJson, ')
          ..write('interestCodesJson: $interestCodesJson, ')
          ..write('targetDurationMinutes: $targetDurationMinutes, ')
          ..write('selectionConfigJson: $selectionConfigJson, ')
          ..write('updatedAtMs: $updatedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    titleRu,
    titleEn,
    sessionMode,
    minCefrLevel,
    recommendedForLevelsJson,
    interestCodesJson,
    targetDurationMinutes,
    selectionConfigJson,
    updatedAtMs,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedPreset &&
          other.id == this.id &&
          other.titleRu == this.titleRu &&
          other.titleEn == this.titleEn &&
          other.sessionMode == this.sessionMode &&
          other.minCefrLevel == this.minCefrLevel &&
          other.recommendedForLevelsJson == this.recommendedForLevelsJson &&
          other.interestCodesJson == this.interestCodesJson &&
          other.targetDurationMinutes == this.targetDurationMinutes &&
          other.selectionConfigJson == this.selectionConfigJson &&
          other.updatedAtMs == this.updatedAtMs);
}

class CachedPresetsCompanion extends UpdateCompanion<CachedPreset> {
  final Value<String?> id;
  final Value<String> titleRu;
  final Value<String> titleEn;
  final Value<String> sessionMode;
  final Value<String> minCefrLevel;
  final Value<String> recommendedForLevelsJson;
  final Value<String> interestCodesJson;
  final Value<int> targetDurationMinutes;
  final Value<String> selectionConfigJson;
  final Value<int> updatedAtMs;
  final Value<int> rowid;
  const CachedPresetsCompanion({
    this.id = const Value.absent(),
    this.titleRu = const Value.absent(),
    this.titleEn = const Value.absent(),
    this.sessionMode = const Value.absent(),
    this.minCefrLevel = const Value.absent(),
    this.recommendedForLevelsJson = const Value.absent(),
    this.interestCodesJson = const Value.absent(),
    this.targetDurationMinutes = const Value.absent(),
    this.selectionConfigJson = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedPresetsCompanion.insert({
    this.id = const Value.absent(),
    required String titleRu,
    required String titleEn,
    required String sessionMode,
    required String minCefrLevel,
    this.recommendedForLevelsJson = const Value.absent(),
    this.interestCodesJson = const Value.absent(),
    required int targetDurationMinutes,
    this.selectionConfigJson = const Value.absent(),
    required int updatedAtMs,
    this.rowid = const Value.absent(),
  }) : titleRu = Value(titleRu),
       titleEn = Value(titleEn),
       sessionMode = Value(sessionMode),
       minCefrLevel = Value(minCefrLevel),
       targetDurationMinutes = Value(targetDurationMinutes),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<CachedPreset> custom({
    Expression<String>? id,
    Expression<String>? titleRu,
    Expression<String>? titleEn,
    Expression<String>? sessionMode,
    Expression<String>? minCefrLevel,
    Expression<String>? recommendedForLevelsJson,
    Expression<String>? interestCodesJson,
    Expression<int>? targetDurationMinutes,
    Expression<String>? selectionConfigJson,
    Expression<int>? updatedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (titleRu != null) 'title_ru': titleRu,
      if (titleEn != null) 'title_en': titleEn,
      if (sessionMode != null) 'session_mode': sessionMode,
      if (minCefrLevel != null) 'min_cefr_level': minCefrLevel,
      if (recommendedForLevelsJson != null)
        'recommended_for_levels_json': recommendedForLevelsJson,
      if (interestCodesJson != null) 'interest_codes_json': interestCodesJson,
      if (targetDurationMinutes != null)
        'target_duration_minutes': targetDurationMinutes,
      if (selectionConfigJson != null)
        'selection_config_json': selectionConfigJson,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedPresetsCompanion copyWith({
    Value<String?>? id,
    Value<String>? titleRu,
    Value<String>? titleEn,
    Value<String>? sessionMode,
    Value<String>? minCefrLevel,
    Value<String>? recommendedForLevelsJson,
    Value<String>? interestCodesJson,
    Value<int>? targetDurationMinutes,
    Value<String>? selectionConfigJson,
    Value<int>? updatedAtMs,
    Value<int>? rowid,
  }) {
    return CachedPresetsCompanion(
      id: id ?? this.id,
      titleRu: titleRu ?? this.titleRu,
      titleEn: titleEn ?? this.titleEn,
      sessionMode: sessionMode ?? this.sessionMode,
      minCefrLevel: minCefrLevel ?? this.minCefrLevel,
      recommendedForLevelsJson:
          recommendedForLevelsJson ?? this.recommendedForLevelsJson,
      interestCodesJson: interestCodesJson ?? this.interestCodesJson,
      targetDurationMinutes:
          targetDurationMinutes ?? this.targetDurationMinutes,
      selectionConfigJson: selectionConfigJson ?? this.selectionConfigJson,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (titleRu.present) {
      map['title_ru'] = Variable<String>(titleRu.value);
    }
    if (titleEn.present) {
      map['title_en'] = Variable<String>(titleEn.value);
    }
    if (sessionMode.present) {
      map['session_mode'] = Variable<String>(sessionMode.value);
    }
    if (minCefrLevel.present) {
      map['min_cefr_level'] = Variable<String>(minCefrLevel.value);
    }
    if (recommendedForLevelsJson.present) {
      map['recommended_for_levels_json'] = Variable<String>(
        recommendedForLevelsJson.value,
      );
    }
    if (interestCodesJson.present) {
      map['interest_codes_json'] = Variable<String>(interestCodesJson.value);
    }
    if (targetDurationMinutes.present) {
      map['target_duration_minutes'] = Variable<int>(
        targetDurationMinutes.value,
      );
    }
    if (selectionConfigJson.present) {
      map['selection_config_json'] = Variable<String>(
        selectionConfigJson.value,
      );
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedPresetsCompanion(')
          ..write('id: $id, ')
          ..write('titleRu: $titleRu, ')
          ..write('titleEn: $titleEn, ')
          ..write('sessionMode: $sessionMode, ')
          ..write('minCefrLevel: $minCefrLevel, ')
          ..write('recommendedForLevelsJson: $recommendedForLevelsJson, ')
          ..write('interestCodesJson: $interestCodesJson, ')
          ..write('targetDurationMinutes: $targetDurationMinutes, ')
          ..write('selectionConfigJson: $selectionConfigJson, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class CachedReadingPassages extends Table
    with TableInfo<CachedReadingPassages, CachedReadingPassage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  CachedReadingPassages(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY',
  );
  static const VerificationMeta _sourceTestIdMeta = const VerificationMeta(
    'sourceTestId',
  );
  late final GeneratedColumn<String> sourceTestId = GeneratedColumn<String>(
    'source_test_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _passageNumberMeta = const VerificationMeta(
    'passageNumber',
  );
  late final GeneratedColumn<int> passageNumber = GeneratedColumn<int>(
    'passage_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (passage_number > 0)',
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _subtitleMeta = const VerificationMeta(
    'subtitle',
  );
  late final GeneratedColumn<String> subtitle = GeneratedColumn<String>(
    'subtitle',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'\'',
    defaultValue: const CustomExpression('\'\''),
  );
  static const VerificationMeta _bodyTextMeta = const VerificationMeta(
    'bodyText',
  );
  late final GeneratedColumn<String> bodyText = GeneratedColumn<String>(
    'body_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _paragraphsJsonMeta = const VerificationMeta(
    'paragraphsJson',
  );
  late final GeneratedColumn<String> paragraphsJson = GeneratedColumn<String>(
    'paragraphs_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'[]\'',
    defaultValue: const CustomExpression('\'[]\''),
  );
  static const VerificationMeta _wordCountMeta = const VerificationMeta(
    'wordCount',
  );
  late final GeneratedColumn<int> wordCount = GeneratedColumn<int>(
    'word_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (word_count > 0)',
  );
  static const VerificationMeta _estimatedMinutesMeta = const VerificationMeta(
    'estimatedMinutes',
  );
  late final GeneratedColumn<int> estimatedMinutes = GeneratedColumn<int>(
    'estimated_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (estimated_minutes > 0)',
  );
  static const VerificationMeta _primaryInterestMeta = const VerificationMeta(
    'primaryInterest',
  );
  late final GeneratedColumn<String> primaryInterest = GeneratedColumn<String>(
    'primary_interest',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _interestCodesJsonMeta = const VerificationMeta(
    'interestCodesJson',
  );
  late final GeneratedColumn<String> interestCodesJson =
      GeneratedColumn<String>(
        'interest_codes_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: 'NOT NULL DEFAULT \'[]\'',
        defaultValue: const CustomExpression('\'[]\''),
      );
  static const VerificationMeta _subtopicsJsonMeta = const VerificationMeta(
    'subtopicsJson',
  );
  late final GeneratedColumn<String> subtopicsJson = GeneratedColumn<String>(
    'subtopics_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'[]\'',
    defaultValue: const CustomExpression('\'[]\''),
  );
  static const VerificationMeta _cefrLevelMeta = const VerificationMeta(
    'cefrLevel',
  );
  late final GeneratedColumn<String> cefrLevel = GeneratedColumn<String>(
    'cefr_level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (cefr_level IN (\'A1\', \'A2\', \'B1\', \'B2\', \'C1\', \'C2\'))',
  );
  static const VerificationMeta _difficultyEloMeta = const VerificationMeta(
    'difficultyElo',
  );
  late final GeneratedColumn<int> difficultyElo = GeneratedColumn<int>(
    'difficulty_elo',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000)',
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _localStatusMeta = const VerificationMeta(
    'localStatus',
  );
  late final GeneratedColumn<String> localStatus = GeneratedColumn<String>(
    'local_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'not_started\' CHECK (local_status IN (\'not_started\', \'in_progress\', \'completed\'))',
    defaultValue: const CustomExpression('\'not_started\''),
  );
  static const VerificationMeta _localSessionIdMeta = const VerificationMeta(
    'localSessionId',
  );
  late final GeneratedColumn<String> localSessionId = GeneratedColumn<String>(
    'local_session_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _localAnswersJsonMeta = const VerificationMeta(
    'localAnswersJson',
  );
  late final GeneratedColumn<String> localAnswersJson = GeneratedColumn<String>(
    'local_answers_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'{}\'',
    defaultValue: const CustomExpression('\'{}\''),
  );
  static const VerificationMeta _localElapsedSecondsMeta =
      const VerificationMeta('localElapsedSeconds');
  late final GeneratedColumn<int> localElapsedSeconds = GeneratedColumn<int>(
    'local_elapsed_seconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (local_elapsed_seconds >= 0)',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _localLastAccuracyRatioMeta =
      const VerificationMeta('localLastAccuracyRatio');
  late final GeneratedColumn<double> localLastAccuracyRatio =
      GeneratedColumn<double>(
        'local_last_accuracy_ratio',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
        $customConstraints: 'CHECK (local_last_accuracy_ratio IS NULL OR local_last_accuracy_ratio BETWEEN 0.0 AND 1.0)',
      );
  static const VerificationMeta _localCompletedAtMsMeta =
      const VerificationMeta('localCompletedAtMs');
  late final GeneratedColumn<int> localCompletedAtMs = GeneratedColumn<int>(
    'local_completed_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sourceTestId,
    passageNumber,
    title,
    subtitle,
    bodyText,
    paragraphsJson,
    wordCount,
    estimatedMinutes,
    primaryInterest,
    interestCodesJson,
    subtopicsJson,
    cefrLevel,
    difficultyElo,
    updatedAtMs,
    localStatus,
    localSessionId,
    localAnswersJson,
    localElapsedSeconds,
    localLastAccuracyRatio,
    localCompletedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_reading_passages';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedReadingPassage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('source_test_id')) {
      context.handle(
        _sourceTestIdMeta,
        sourceTestId.isAcceptableOrUnknown(
          data['source_test_id']!,
          _sourceTestIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceTestIdMeta);
    }
    if (data.containsKey('passage_number')) {
      context.handle(
        _passageNumberMeta,
        passageNumber.isAcceptableOrUnknown(
          data['passage_number']!,
          _passageNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_passageNumberMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('subtitle')) {
      context.handle(
        _subtitleMeta,
        subtitle.isAcceptableOrUnknown(data['subtitle']!, _subtitleMeta),
      );
    }
    if (data.containsKey('body_text')) {
      context.handle(
        _bodyTextMeta,
        bodyText.isAcceptableOrUnknown(data['body_text']!, _bodyTextMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyTextMeta);
    }
    if (data.containsKey('paragraphs_json')) {
      context.handle(
        _paragraphsJsonMeta,
        paragraphsJson.isAcceptableOrUnknown(
          data['paragraphs_json']!,
          _paragraphsJsonMeta,
        ),
      );
    }
    if (data.containsKey('word_count')) {
      context.handle(
        _wordCountMeta,
        wordCount.isAcceptableOrUnknown(data['word_count']!, _wordCountMeta),
      );
    } else if (isInserting) {
      context.missing(_wordCountMeta);
    }
    if (data.containsKey('estimated_minutes')) {
      context.handle(
        _estimatedMinutesMeta,
        estimatedMinutes.isAcceptableOrUnknown(
          data['estimated_minutes']!,
          _estimatedMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_estimatedMinutesMeta);
    }
    if (data.containsKey('primary_interest')) {
      context.handle(
        _primaryInterestMeta,
        primaryInterest.isAcceptableOrUnknown(
          data['primary_interest']!,
          _primaryInterestMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_primaryInterestMeta);
    }
    if (data.containsKey('interest_codes_json')) {
      context.handle(
        _interestCodesJsonMeta,
        interestCodesJson.isAcceptableOrUnknown(
          data['interest_codes_json']!,
          _interestCodesJsonMeta,
        ),
      );
    }
    if (data.containsKey('subtopics_json')) {
      context.handle(
        _subtopicsJsonMeta,
        subtopicsJson.isAcceptableOrUnknown(
          data['subtopics_json']!,
          _subtopicsJsonMeta,
        ),
      );
    }
    if (data.containsKey('cefr_level')) {
      context.handle(
        _cefrLevelMeta,
        cefrLevel.isAcceptableOrUnknown(data['cefr_level']!, _cefrLevelMeta),
      );
    } else if (isInserting) {
      context.missing(_cefrLevelMeta);
    }
    if (data.containsKey('difficulty_elo')) {
      context.handle(
        _difficultyEloMeta,
        difficultyElo.isAcceptableOrUnknown(
          data['difficulty_elo']!,
          _difficultyEloMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_difficultyEloMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    if (data.containsKey('local_status')) {
      context.handle(
        _localStatusMeta,
        localStatus.isAcceptableOrUnknown(
          data['local_status']!,
          _localStatusMeta,
        ),
      );
    }
    if (data.containsKey('local_session_id')) {
      context.handle(
        _localSessionIdMeta,
        localSessionId.isAcceptableOrUnknown(
          data['local_session_id']!,
          _localSessionIdMeta,
        ),
      );
    }
    if (data.containsKey('local_answers_json')) {
      context.handle(
        _localAnswersJsonMeta,
        localAnswersJson.isAcceptableOrUnknown(
          data['local_answers_json']!,
          _localAnswersJsonMeta,
        ),
      );
    }
    if (data.containsKey('local_elapsed_seconds')) {
      context.handle(
        _localElapsedSecondsMeta,
        localElapsedSeconds.isAcceptableOrUnknown(
          data['local_elapsed_seconds']!,
          _localElapsedSecondsMeta,
        ),
      );
    }
    if (data.containsKey('local_last_accuracy_ratio')) {
      context.handle(
        _localLastAccuracyRatioMeta,
        localLastAccuracyRatio.isAcceptableOrUnknown(
          data['local_last_accuracy_ratio']!,
          _localLastAccuracyRatioMeta,
        ),
      );
    }
    if (data.containsKey('local_completed_at_ms')) {
      context.handle(
        _localCompletedAtMsMeta,
        localCompletedAtMs.isAcceptableOrUnknown(
          data['local_completed_at_ms']!,
          _localCompletedAtMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedReadingPassage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedReadingPassage(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      ),
      sourceTestId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_test_id'],
      )!,
      passageNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}passage_number'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      subtitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtitle'],
      )!,
      bodyText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body_text'],
      )!,
      paragraphsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}paragraphs_json'],
      )!,
      wordCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}word_count'],
      )!,
      estimatedMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}estimated_minutes'],
      )!,
      primaryInterest: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}primary_interest'],
      )!,
      interestCodesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}interest_codes_json'],
      )!,
      subtopicsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}subtopics_json'],
      )!,
      cefrLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cefr_level'],
      )!,
      difficultyElo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}difficulty_elo'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
      localStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_status'],
      )!,
      localSessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_session_id'],
      ),
      localAnswersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_answers_json'],
      )!,
      localElapsedSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_elapsed_seconds'],
      )!,
      localLastAccuracyRatio: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}local_last_accuracy_ratio'],
      ),
      localCompletedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_completed_at_ms'],
      ),
    );
  }

  @override
  CachedReadingPassages createAlias(String alias) {
    return CachedReadingPassages(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class CachedReadingPassage extends DataClass
    implements Insertable<CachedReadingPassage> {
  final String? id;
  final String sourceTestId;
  final int passageNumber;
  final String title;
  final String subtitle;
  final String bodyText;
  final String paragraphsJson;
  final int wordCount;
  final int estimatedMinutes;
  final String primaryInterest;
  final String interestCodesJson;
  final String subtopicsJson;
  final String cefrLevel;
  final int difficultyElo;
  final int updatedAtMs;
  final String localStatus;
  final String? localSessionId;
  final String localAnswersJson;
  final int localElapsedSeconds;
  final double? localLastAccuracyRatio;
  final int? localCompletedAtMs;
  const CachedReadingPassage({
    this.id,
    required this.sourceTestId,
    required this.passageNumber,
    required this.title,
    required this.subtitle,
    required this.bodyText,
    required this.paragraphsJson,
    required this.wordCount,
    required this.estimatedMinutes,
    required this.primaryInterest,
    required this.interestCodesJson,
    required this.subtopicsJson,
    required this.cefrLevel,
    required this.difficultyElo,
    required this.updatedAtMs,
    required this.localStatus,
    this.localSessionId,
    required this.localAnswersJson,
    required this.localElapsedSeconds,
    this.localLastAccuracyRatio,
    this.localCompletedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (!nullToAbsent || id != null) {
      map['id'] = Variable<String>(id);
    }
    map['source_test_id'] = Variable<String>(sourceTestId);
    map['passage_number'] = Variable<int>(passageNumber);
    map['title'] = Variable<String>(title);
    map['subtitle'] = Variable<String>(subtitle);
    map['body_text'] = Variable<String>(bodyText);
    map['paragraphs_json'] = Variable<String>(paragraphsJson);
    map['word_count'] = Variable<int>(wordCount);
    map['estimated_minutes'] = Variable<int>(estimatedMinutes);
    map['primary_interest'] = Variable<String>(primaryInterest);
    map['interest_codes_json'] = Variable<String>(interestCodesJson);
    map['subtopics_json'] = Variable<String>(subtopicsJson);
    map['cefr_level'] = Variable<String>(cefrLevel);
    map['difficulty_elo'] = Variable<int>(difficultyElo);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    map['local_status'] = Variable<String>(localStatus);
    if (!nullToAbsent || localSessionId != null) {
      map['local_session_id'] = Variable<String>(localSessionId);
    }
    map['local_answers_json'] = Variable<String>(localAnswersJson);
    map['local_elapsed_seconds'] = Variable<int>(localElapsedSeconds);
    if (!nullToAbsent || localLastAccuracyRatio != null) {
      map['local_last_accuracy_ratio'] = Variable<double>(
        localLastAccuracyRatio,
      );
    }
    if (!nullToAbsent || localCompletedAtMs != null) {
      map['local_completed_at_ms'] = Variable<int>(localCompletedAtMs);
    }
    return map;
  }

  CachedReadingPassagesCompanion toCompanion(bool nullToAbsent) {
    return CachedReadingPassagesCompanion(
      id: id == null && nullToAbsent ? const Value.absent() : Value(id),
      sourceTestId: Value(sourceTestId),
      passageNumber: Value(passageNumber),
      title: Value(title),
      subtitle: Value(subtitle),
      bodyText: Value(bodyText),
      paragraphsJson: Value(paragraphsJson),
      wordCount: Value(wordCount),
      estimatedMinutes: Value(estimatedMinutes),
      primaryInterest: Value(primaryInterest),
      interestCodesJson: Value(interestCodesJson),
      subtopicsJson: Value(subtopicsJson),
      cefrLevel: Value(cefrLevel),
      difficultyElo: Value(difficultyElo),
      updatedAtMs: Value(updatedAtMs),
      localStatus: Value(localStatus),
      localSessionId: localSessionId == null && nullToAbsent
          ? const Value.absent()
          : Value(localSessionId),
      localAnswersJson: Value(localAnswersJson),
      localElapsedSeconds: Value(localElapsedSeconds),
      localLastAccuracyRatio: localLastAccuracyRatio == null && nullToAbsent
          ? const Value.absent()
          : Value(localLastAccuracyRatio),
      localCompletedAtMs: localCompletedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(localCompletedAtMs),
    );
  }

  factory CachedReadingPassage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedReadingPassage(
      id: serializer.fromJson<String?>(json['id']),
      sourceTestId: serializer.fromJson<String>(json['source_test_id']),
      passageNumber: serializer.fromJson<int>(json['passage_number']),
      title: serializer.fromJson<String>(json['title']),
      subtitle: serializer.fromJson<String>(json['subtitle']),
      bodyText: serializer.fromJson<String>(json['body_text']),
      paragraphsJson: serializer.fromJson<String>(json['paragraphs_json']),
      wordCount: serializer.fromJson<int>(json['word_count']),
      estimatedMinutes: serializer.fromJson<int>(json['estimated_minutes']),
      primaryInterest: serializer.fromJson<String>(json['primary_interest']),
      interestCodesJson: serializer.fromJson<String>(
        json['interest_codes_json'],
      ),
      subtopicsJson: serializer.fromJson<String>(json['subtopics_json']),
      cefrLevel: serializer.fromJson<String>(json['cefr_level']),
      difficultyElo: serializer.fromJson<int>(json['difficulty_elo']),
      updatedAtMs: serializer.fromJson<int>(json['updated_at_ms']),
      localStatus: serializer.fromJson<String>(json['local_status']),
      localSessionId: serializer.fromJson<String?>(json['local_session_id']),
      localAnswersJson: serializer.fromJson<String>(json['local_answers_json']),
      localElapsedSeconds: serializer.fromJson<int>(
        json['local_elapsed_seconds'],
      ),
      localLastAccuracyRatio: serializer.fromJson<double?>(
        json['local_last_accuracy_ratio'],
      ),
      localCompletedAtMs: serializer.fromJson<int?>(
        json['local_completed_at_ms'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String?>(id),
      'source_test_id': serializer.toJson<String>(sourceTestId),
      'passage_number': serializer.toJson<int>(passageNumber),
      'title': serializer.toJson<String>(title),
      'subtitle': serializer.toJson<String>(subtitle),
      'body_text': serializer.toJson<String>(bodyText),
      'paragraphs_json': serializer.toJson<String>(paragraphsJson),
      'word_count': serializer.toJson<int>(wordCount),
      'estimated_minutes': serializer.toJson<int>(estimatedMinutes),
      'primary_interest': serializer.toJson<String>(primaryInterest),
      'interest_codes_json': serializer.toJson<String>(interestCodesJson),
      'subtopics_json': serializer.toJson<String>(subtopicsJson),
      'cefr_level': serializer.toJson<String>(cefrLevel),
      'difficulty_elo': serializer.toJson<int>(difficultyElo),
      'updated_at_ms': serializer.toJson<int>(updatedAtMs),
      'local_status': serializer.toJson<String>(localStatus),
      'local_session_id': serializer.toJson<String?>(localSessionId),
      'local_answers_json': serializer.toJson<String>(localAnswersJson),
      'local_elapsed_seconds': serializer.toJson<int>(localElapsedSeconds),
      'local_last_accuracy_ratio': serializer.toJson<double?>(
        localLastAccuracyRatio,
      ),
      'local_completed_at_ms': serializer.toJson<int?>(localCompletedAtMs),
    };
  }

  CachedReadingPassage copyWith({
    Value<String?> id = const Value.absent(),
    String? sourceTestId,
    int? passageNumber,
    String? title,
    String? subtitle,
    String? bodyText,
    String? paragraphsJson,
    int? wordCount,
    int? estimatedMinutes,
    String? primaryInterest,
    String? interestCodesJson,
    String? subtopicsJson,
    String? cefrLevel,
    int? difficultyElo,
    int? updatedAtMs,
    String? localStatus,
    Value<String?> localSessionId = const Value.absent(),
    String? localAnswersJson,
    int? localElapsedSeconds,
    Value<double?> localLastAccuracyRatio = const Value.absent(),
    Value<int?> localCompletedAtMs = const Value.absent(),
  }) => CachedReadingPassage(
    id: id.present ? id.value : this.id,
    sourceTestId: sourceTestId ?? this.sourceTestId,
    passageNumber: passageNumber ?? this.passageNumber,
    title: title ?? this.title,
    subtitle: subtitle ?? this.subtitle,
    bodyText: bodyText ?? this.bodyText,
    paragraphsJson: paragraphsJson ?? this.paragraphsJson,
    wordCount: wordCount ?? this.wordCount,
    estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
    primaryInterest: primaryInterest ?? this.primaryInterest,
    interestCodesJson: interestCodesJson ?? this.interestCodesJson,
    subtopicsJson: subtopicsJson ?? this.subtopicsJson,
    cefrLevel: cefrLevel ?? this.cefrLevel,
    difficultyElo: difficultyElo ?? this.difficultyElo,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    localStatus: localStatus ?? this.localStatus,
    localSessionId: localSessionId.present
        ? localSessionId.value
        : this.localSessionId,
    localAnswersJson: localAnswersJson ?? this.localAnswersJson,
    localElapsedSeconds: localElapsedSeconds ?? this.localElapsedSeconds,
    localLastAccuracyRatio: localLastAccuracyRatio.present
        ? localLastAccuracyRatio.value
        : this.localLastAccuracyRatio,
    localCompletedAtMs: localCompletedAtMs.present
        ? localCompletedAtMs.value
        : this.localCompletedAtMs,
  );
  CachedReadingPassage copyWithCompanion(CachedReadingPassagesCompanion data) {
    return CachedReadingPassage(
      id: data.id.present ? data.id.value : this.id,
      sourceTestId: data.sourceTestId.present
          ? data.sourceTestId.value
          : this.sourceTestId,
      passageNumber: data.passageNumber.present
          ? data.passageNumber.value
          : this.passageNumber,
      title: data.title.present ? data.title.value : this.title,
      subtitle: data.subtitle.present ? data.subtitle.value : this.subtitle,
      bodyText: data.bodyText.present ? data.bodyText.value : this.bodyText,
      paragraphsJson: data.paragraphsJson.present
          ? data.paragraphsJson.value
          : this.paragraphsJson,
      wordCount: data.wordCount.present ? data.wordCount.value : this.wordCount,
      estimatedMinutes: data.estimatedMinutes.present
          ? data.estimatedMinutes.value
          : this.estimatedMinutes,
      primaryInterest: data.primaryInterest.present
          ? data.primaryInterest.value
          : this.primaryInterest,
      interestCodesJson: data.interestCodesJson.present
          ? data.interestCodesJson.value
          : this.interestCodesJson,
      subtopicsJson: data.subtopicsJson.present
          ? data.subtopicsJson.value
          : this.subtopicsJson,
      cefrLevel: data.cefrLevel.present ? data.cefrLevel.value : this.cefrLevel,
      difficultyElo: data.difficultyElo.present
          ? data.difficultyElo.value
          : this.difficultyElo,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
      localStatus: data.localStatus.present
          ? data.localStatus.value
          : this.localStatus,
      localSessionId: data.localSessionId.present
          ? data.localSessionId.value
          : this.localSessionId,
      localAnswersJson: data.localAnswersJson.present
          ? data.localAnswersJson.value
          : this.localAnswersJson,
      localElapsedSeconds: data.localElapsedSeconds.present
          ? data.localElapsedSeconds.value
          : this.localElapsedSeconds,
      localLastAccuracyRatio: data.localLastAccuracyRatio.present
          ? data.localLastAccuracyRatio.value
          : this.localLastAccuracyRatio,
      localCompletedAtMs: data.localCompletedAtMs.present
          ? data.localCompletedAtMs.value
          : this.localCompletedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedReadingPassage(')
          ..write('id: $id, ')
          ..write('sourceTestId: $sourceTestId, ')
          ..write('passageNumber: $passageNumber, ')
          ..write('title: $title, ')
          ..write('subtitle: $subtitle, ')
          ..write('bodyText: $bodyText, ')
          ..write('paragraphsJson: $paragraphsJson, ')
          ..write('wordCount: $wordCount, ')
          ..write('estimatedMinutes: $estimatedMinutes, ')
          ..write('primaryInterest: $primaryInterest, ')
          ..write('interestCodesJson: $interestCodesJson, ')
          ..write('subtopicsJson: $subtopicsJson, ')
          ..write('cefrLevel: $cefrLevel, ')
          ..write('difficultyElo: $difficultyElo, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('localStatus: $localStatus, ')
          ..write('localSessionId: $localSessionId, ')
          ..write('localAnswersJson: $localAnswersJson, ')
          ..write('localElapsedSeconds: $localElapsedSeconds, ')
          ..write('localLastAccuracyRatio: $localLastAccuracyRatio, ')
          ..write('localCompletedAtMs: $localCompletedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    sourceTestId,
    passageNumber,
    title,
    subtitle,
    bodyText,
    paragraphsJson,
    wordCount,
    estimatedMinutes,
    primaryInterest,
    interestCodesJson,
    subtopicsJson,
    cefrLevel,
    difficultyElo,
    updatedAtMs,
    localStatus,
    localSessionId,
    localAnswersJson,
    localElapsedSeconds,
    localLastAccuracyRatio,
    localCompletedAtMs,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedReadingPassage &&
          other.id == this.id &&
          other.sourceTestId == this.sourceTestId &&
          other.passageNumber == this.passageNumber &&
          other.title == this.title &&
          other.subtitle == this.subtitle &&
          other.bodyText == this.bodyText &&
          other.paragraphsJson == this.paragraphsJson &&
          other.wordCount == this.wordCount &&
          other.estimatedMinutes == this.estimatedMinutes &&
          other.primaryInterest == this.primaryInterest &&
          other.interestCodesJson == this.interestCodesJson &&
          other.subtopicsJson == this.subtopicsJson &&
          other.cefrLevel == this.cefrLevel &&
          other.difficultyElo == this.difficultyElo &&
          other.updatedAtMs == this.updatedAtMs &&
          other.localStatus == this.localStatus &&
          other.localSessionId == this.localSessionId &&
          other.localAnswersJson == this.localAnswersJson &&
          other.localElapsedSeconds == this.localElapsedSeconds &&
          other.localLastAccuracyRatio == this.localLastAccuracyRatio &&
          other.localCompletedAtMs == this.localCompletedAtMs);
}

class CachedReadingPassagesCompanion
    extends UpdateCompanion<CachedReadingPassage> {
  final Value<String?> id;
  final Value<String> sourceTestId;
  final Value<int> passageNumber;
  final Value<String> title;
  final Value<String> subtitle;
  final Value<String> bodyText;
  final Value<String> paragraphsJson;
  final Value<int> wordCount;
  final Value<int> estimatedMinutes;
  final Value<String> primaryInterest;
  final Value<String> interestCodesJson;
  final Value<String> subtopicsJson;
  final Value<String> cefrLevel;
  final Value<int> difficultyElo;
  final Value<int> updatedAtMs;
  final Value<String> localStatus;
  final Value<String?> localSessionId;
  final Value<String> localAnswersJson;
  final Value<int> localElapsedSeconds;
  final Value<double?> localLastAccuracyRatio;
  final Value<int?> localCompletedAtMs;
  final Value<int> rowid;
  const CachedReadingPassagesCompanion({
    this.id = const Value.absent(),
    this.sourceTestId = const Value.absent(),
    this.passageNumber = const Value.absent(),
    this.title = const Value.absent(),
    this.subtitle = const Value.absent(),
    this.bodyText = const Value.absent(),
    this.paragraphsJson = const Value.absent(),
    this.wordCount = const Value.absent(),
    this.estimatedMinutes = const Value.absent(),
    this.primaryInterest = const Value.absent(),
    this.interestCodesJson = const Value.absent(),
    this.subtopicsJson = const Value.absent(),
    this.cefrLevel = const Value.absent(),
    this.difficultyElo = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.localStatus = const Value.absent(),
    this.localSessionId = const Value.absent(),
    this.localAnswersJson = const Value.absent(),
    this.localElapsedSeconds = const Value.absent(),
    this.localLastAccuracyRatio = const Value.absent(),
    this.localCompletedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedReadingPassagesCompanion.insert({
    this.id = const Value.absent(),
    required String sourceTestId,
    required int passageNumber,
    required String title,
    this.subtitle = const Value.absent(),
    required String bodyText,
    this.paragraphsJson = const Value.absent(),
    required int wordCount,
    required int estimatedMinutes,
    required String primaryInterest,
    this.interestCodesJson = const Value.absent(),
    this.subtopicsJson = const Value.absent(),
    required String cefrLevel,
    required int difficultyElo,
    required int updatedAtMs,
    this.localStatus = const Value.absent(),
    this.localSessionId = const Value.absent(),
    this.localAnswersJson = const Value.absent(),
    this.localElapsedSeconds = const Value.absent(),
    this.localLastAccuracyRatio = const Value.absent(),
    this.localCompletedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : sourceTestId = Value(sourceTestId),
       passageNumber = Value(passageNumber),
       title = Value(title),
       bodyText = Value(bodyText),
       wordCount = Value(wordCount),
       estimatedMinutes = Value(estimatedMinutes),
       primaryInterest = Value(primaryInterest),
       cefrLevel = Value(cefrLevel),
       difficultyElo = Value(difficultyElo),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<CachedReadingPassage> custom({
    Expression<String>? id,
    Expression<String>? sourceTestId,
    Expression<int>? passageNumber,
    Expression<String>? title,
    Expression<String>? subtitle,
    Expression<String>? bodyText,
    Expression<String>? paragraphsJson,
    Expression<int>? wordCount,
    Expression<int>? estimatedMinutes,
    Expression<String>? primaryInterest,
    Expression<String>? interestCodesJson,
    Expression<String>? subtopicsJson,
    Expression<String>? cefrLevel,
    Expression<int>? difficultyElo,
    Expression<int>? updatedAtMs,
    Expression<String>? localStatus,
    Expression<String>? localSessionId,
    Expression<String>? localAnswersJson,
    Expression<int>? localElapsedSeconds,
    Expression<double>? localLastAccuracyRatio,
    Expression<int>? localCompletedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourceTestId != null) 'source_test_id': sourceTestId,
      if (passageNumber != null) 'passage_number': passageNumber,
      if (title != null) 'title': title,
      if (subtitle != null) 'subtitle': subtitle,
      if (bodyText != null) 'body_text': bodyText,
      if (paragraphsJson != null) 'paragraphs_json': paragraphsJson,
      if (wordCount != null) 'word_count': wordCount,
      if (estimatedMinutes != null) 'estimated_minutes': estimatedMinutes,
      if (primaryInterest != null) 'primary_interest': primaryInterest,
      if (interestCodesJson != null) 'interest_codes_json': interestCodesJson,
      if (subtopicsJson != null) 'subtopics_json': subtopicsJson,
      if (cefrLevel != null) 'cefr_level': cefrLevel,
      if (difficultyElo != null) 'difficulty_elo': difficultyElo,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (localStatus != null) 'local_status': localStatus,
      if (localSessionId != null) 'local_session_id': localSessionId,
      if (localAnswersJson != null) 'local_answers_json': localAnswersJson,
      if (localElapsedSeconds != null)
        'local_elapsed_seconds': localElapsedSeconds,
      if (localLastAccuracyRatio != null)
        'local_last_accuracy_ratio': localLastAccuracyRatio,
      if (localCompletedAtMs != null)
        'local_completed_at_ms': localCompletedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedReadingPassagesCompanion copyWith({
    Value<String?>? id,
    Value<String>? sourceTestId,
    Value<int>? passageNumber,
    Value<String>? title,
    Value<String>? subtitle,
    Value<String>? bodyText,
    Value<String>? paragraphsJson,
    Value<int>? wordCount,
    Value<int>? estimatedMinutes,
    Value<String>? primaryInterest,
    Value<String>? interestCodesJson,
    Value<String>? subtopicsJson,
    Value<String>? cefrLevel,
    Value<int>? difficultyElo,
    Value<int>? updatedAtMs,
    Value<String>? localStatus,
    Value<String?>? localSessionId,
    Value<String>? localAnswersJson,
    Value<int>? localElapsedSeconds,
    Value<double?>? localLastAccuracyRatio,
    Value<int?>? localCompletedAtMs,
    Value<int>? rowid,
  }) {
    return CachedReadingPassagesCompanion(
      id: id ?? this.id,
      sourceTestId: sourceTestId ?? this.sourceTestId,
      passageNumber: passageNumber ?? this.passageNumber,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      bodyText: bodyText ?? this.bodyText,
      paragraphsJson: paragraphsJson ?? this.paragraphsJson,
      wordCount: wordCount ?? this.wordCount,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      primaryInterest: primaryInterest ?? this.primaryInterest,
      interestCodesJson: interestCodesJson ?? this.interestCodesJson,
      subtopicsJson: subtopicsJson ?? this.subtopicsJson,
      cefrLevel: cefrLevel ?? this.cefrLevel,
      difficultyElo: difficultyElo ?? this.difficultyElo,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      localStatus: localStatus ?? this.localStatus,
      localSessionId: localSessionId ?? this.localSessionId,
      localAnswersJson: localAnswersJson ?? this.localAnswersJson,
      localElapsedSeconds: localElapsedSeconds ?? this.localElapsedSeconds,
      localLastAccuracyRatio:
          localLastAccuracyRatio ?? this.localLastAccuracyRatio,
      localCompletedAtMs: localCompletedAtMs ?? this.localCompletedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sourceTestId.present) {
      map['source_test_id'] = Variable<String>(sourceTestId.value);
    }
    if (passageNumber.present) {
      map['passage_number'] = Variable<int>(passageNumber.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (subtitle.present) {
      map['subtitle'] = Variable<String>(subtitle.value);
    }
    if (bodyText.present) {
      map['body_text'] = Variable<String>(bodyText.value);
    }
    if (paragraphsJson.present) {
      map['paragraphs_json'] = Variable<String>(paragraphsJson.value);
    }
    if (wordCount.present) {
      map['word_count'] = Variable<int>(wordCount.value);
    }
    if (estimatedMinutes.present) {
      map['estimated_minutes'] = Variable<int>(estimatedMinutes.value);
    }
    if (primaryInterest.present) {
      map['primary_interest'] = Variable<String>(primaryInterest.value);
    }
    if (interestCodesJson.present) {
      map['interest_codes_json'] = Variable<String>(interestCodesJson.value);
    }
    if (subtopicsJson.present) {
      map['subtopics_json'] = Variable<String>(subtopicsJson.value);
    }
    if (cefrLevel.present) {
      map['cefr_level'] = Variable<String>(cefrLevel.value);
    }
    if (difficultyElo.present) {
      map['difficulty_elo'] = Variable<int>(difficultyElo.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (localStatus.present) {
      map['local_status'] = Variable<String>(localStatus.value);
    }
    if (localSessionId.present) {
      map['local_session_id'] = Variable<String>(localSessionId.value);
    }
    if (localAnswersJson.present) {
      map['local_answers_json'] = Variable<String>(localAnswersJson.value);
    }
    if (localElapsedSeconds.present) {
      map['local_elapsed_seconds'] = Variable<int>(localElapsedSeconds.value);
    }
    if (localLastAccuracyRatio.present) {
      map['local_last_accuracy_ratio'] = Variable<double>(
        localLastAccuracyRatio.value,
      );
    }
    if (localCompletedAtMs.present) {
      map['local_completed_at_ms'] = Variable<int>(localCompletedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedReadingPassagesCompanion(')
          ..write('id: $id, ')
          ..write('sourceTestId: $sourceTestId, ')
          ..write('passageNumber: $passageNumber, ')
          ..write('title: $title, ')
          ..write('subtitle: $subtitle, ')
          ..write('bodyText: $bodyText, ')
          ..write('paragraphsJson: $paragraphsJson, ')
          ..write('wordCount: $wordCount, ')
          ..write('estimatedMinutes: $estimatedMinutes, ')
          ..write('primaryInterest: $primaryInterest, ')
          ..write('interestCodesJson: $interestCodesJson, ')
          ..write('subtopicsJson: $subtopicsJson, ')
          ..write('cefrLevel: $cefrLevel, ')
          ..write('difficultyElo: $difficultyElo, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('localStatus: $localStatus, ')
          ..write('localSessionId: $localSessionId, ')
          ..write('localAnswersJson: $localAnswersJson, ')
          ..write('localElapsedSeconds: $localElapsedSeconds, ')
          ..write('localLastAccuracyRatio: $localLastAccuracyRatio, ')
          ..write('localCompletedAtMs: $localCompletedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class CachedReadingGroups extends Table
    with TableInfo<CachedReadingGroups, CachedReadingGroup> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  CachedReadingGroups(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY',
  );
  static const VerificationMeta _passageIdMeta = const VerificationMeta(
    'passageId',
  );
  late final GeneratedColumn<String> passageId = GeneratedColumn<String>(
    'passage_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES cached_reading_passages(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (sort_order >= 0)',
  );
  static const VerificationMeta _questionTypeMeta = const VerificationMeta(
    'questionType',
  );
  late final GeneratedColumn<String> questionType = GeneratedColumn<String>(
    'question_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _selectionModeMeta = const VerificationMeta(
    'selectionMode',
  );
  late final GeneratedColumn<String> selectionMode = GeneratedColumn<String>(
    'selection_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'single\' CHECK (selection_mode IN (\'single\', \'multiple\'))',
    defaultValue: const CustomExpression('\'single\''),
  );
  static const VerificationMeta _instructionMeta = const VerificationMeta(
    'instruction',
  );
  late final GeneratedColumn<String> instruction = GeneratedColumn<String>(
    'instruction',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _contextTitleMeta = const VerificationMeta(
    'contextTitle',
  );
  late final GeneratedColumn<String> contextTitle = GeneratedColumn<String>(
    'context_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _contextTextMeta = const VerificationMeta(
    'contextText',
  );
  late final GeneratedColumn<String> contextText = GeneratedColumn<String>(
    'context_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _hasWordBankMeta = const VerificationMeta(
    'hasWordBank',
  );
  late final GeneratedColumn<int> hasWordBank = GeneratedColumn<int>(
    'has_word_bank',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (has_word_bank IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _requiresMediaMeta = const VerificationMeta(
    'requiresMedia',
  );
  late final GeneratedColumn<int> requiresMedia = GeneratedColumn<int>(
    'requires_media',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0 CHECK (requires_media IN (0, 1))',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _mediaStatusMeta = const VerificationMeta(
    'mediaStatus',
  );
  late final GeneratedColumn<String> mediaStatus = GeneratedColumn<String>(
    'media_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'not_required\' CHECK (media_status IN (\'not_required\', \'missing_image_text_only\', \'ready\'))',
    defaultValue: const CustomExpression('\'not_required\''),
  );
  static const VerificationMeta _optionsJsonMeta = const VerificationMeta(
    'optionsJson',
  );
  late final GeneratedColumn<String> optionsJson = GeneratedColumn<String>(
    'options_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'[]\'',
    defaultValue: const CustomExpression('\'[]\''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    passageId,
    sortOrder,
    questionType,
    selectionMode,
    instruction,
    contextTitle,
    contextText,
    hasWordBank,
    requiresMedia,
    mediaStatus,
    optionsJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_reading_groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedReadingGroup> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('passage_id')) {
      context.handle(
        _passageIdMeta,
        passageId.isAcceptableOrUnknown(data['passage_id']!, _passageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_passageIdMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    if (data.containsKey('question_type')) {
      context.handle(
        _questionTypeMeta,
        questionType.isAcceptableOrUnknown(
          data['question_type']!,
          _questionTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_questionTypeMeta);
    }
    if (data.containsKey('selection_mode')) {
      context.handle(
        _selectionModeMeta,
        selectionMode.isAcceptableOrUnknown(
          data['selection_mode']!,
          _selectionModeMeta,
        ),
      );
    }
    if (data.containsKey('instruction')) {
      context.handle(
        _instructionMeta,
        instruction.isAcceptableOrUnknown(
          data['instruction']!,
          _instructionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_instructionMeta);
    }
    if (data.containsKey('context_title')) {
      context.handle(
        _contextTitleMeta,
        contextTitle.isAcceptableOrUnknown(
          data['context_title']!,
          _contextTitleMeta,
        ),
      );
    }
    if (data.containsKey('context_text')) {
      context.handle(
        _contextTextMeta,
        contextText.isAcceptableOrUnknown(
          data['context_text']!,
          _contextTextMeta,
        ),
      );
    }
    if (data.containsKey('has_word_bank')) {
      context.handle(
        _hasWordBankMeta,
        hasWordBank.isAcceptableOrUnknown(
          data['has_word_bank']!,
          _hasWordBankMeta,
        ),
      );
    }
    if (data.containsKey('requires_media')) {
      context.handle(
        _requiresMediaMeta,
        requiresMedia.isAcceptableOrUnknown(
          data['requires_media']!,
          _requiresMediaMeta,
        ),
      );
    }
    if (data.containsKey('media_status')) {
      context.handle(
        _mediaStatusMeta,
        mediaStatus.isAcceptableOrUnknown(
          data['media_status']!,
          _mediaStatusMeta,
        ),
      );
    }
    if (data.containsKey('options_json')) {
      context.handle(
        _optionsJsonMeta,
        optionsJson.isAcceptableOrUnknown(
          data['options_json']!,
          _optionsJsonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedReadingGroup map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedReadingGroup(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      ),
      passageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}passage_id'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      questionType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}question_type'],
      )!,
      selectionMode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}selection_mode'],
      )!,
      instruction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}instruction'],
      )!,
      contextTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}context_title'],
      ),
      contextText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}context_text'],
      ),
      hasWordBank: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}has_word_bank'],
      )!,
      requiresMedia: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}requires_media'],
      )!,
      mediaStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_status'],
      )!,
      optionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}options_json'],
      )!,
    );
  }

  @override
  CachedReadingGroups createAlias(String alias) {
    return CachedReadingGroups(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class CachedReadingGroup extends DataClass
    implements Insertable<CachedReadingGroup> {
  final String? id;
  final String passageId;
  final int sortOrder;
  final String questionType;
  final String selectionMode;
  final String instruction;
  final String? contextTitle;
  final String? contextText;
  final int hasWordBank;
  final int requiresMedia;
  final String mediaStatus;
  final String optionsJson;
  const CachedReadingGroup({
    this.id,
    required this.passageId,
    required this.sortOrder,
    required this.questionType,
    required this.selectionMode,
    required this.instruction,
    this.contextTitle,
    this.contextText,
    required this.hasWordBank,
    required this.requiresMedia,
    required this.mediaStatus,
    required this.optionsJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (!nullToAbsent || id != null) {
      map['id'] = Variable<String>(id);
    }
    map['passage_id'] = Variable<String>(passageId);
    map['sort_order'] = Variable<int>(sortOrder);
    map['question_type'] = Variable<String>(questionType);
    map['selection_mode'] = Variable<String>(selectionMode);
    map['instruction'] = Variable<String>(instruction);
    if (!nullToAbsent || contextTitle != null) {
      map['context_title'] = Variable<String>(contextTitle);
    }
    if (!nullToAbsent || contextText != null) {
      map['context_text'] = Variable<String>(contextText);
    }
    map['has_word_bank'] = Variable<int>(hasWordBank);
    map['requires_media'] = Variable<int>(requiresMedia);
    map['media_status'] = Variable<String>(mediaStatus);
    map['options_json'] = Variable<String>(optionsJson);
    return map;
  }

  CachedReadingGroupsCompanion toCompanion(bool nullToAbsent) {
    return CachedReadingGroupsCompanion(
      id: id == null && nullToAbsent ? const Value.absent() : Value(id),
      passageId: Value(passageId),
      sortOrder: Value(sortOrder),
      questionType: Value(questionType),
      selectionMode: Value(selectionMode),
      instruction: Value(instruction),
      contextTitle: contextTitle == null && nullToAbsent
          ? const Value.absent()
          : Value(contextTitle),
      contextText: contextText == null && nullToAbsent
          ? const Value.absent()
          : Value(contextText),
      hasWordBank: Value(hasWordBank),
      requiresMedia: Value(requiresMedia),
      mediaStatus: Value(mediaStatus),
      optionsJson: Value(optionsJson),
    );
  }

  factory CachedReadingGroup.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedReadingGroup(
      id: serializer.fromJson<String?>(json['id']),
      passageId: serializer.fromJson<String>(json['passage_id']),
      sortOrder: serializer.fromJson<int>(json['sort_order']),
      questionType: serializer.fromJson<String>(json['question_type']),
      selectionMode: serializer.fromJson<String>(json['selection_mode']),
      instruction: serializer.fromJson<String>(json['instruction']),
      contextTitle: serializer.fromJson<String?>(json['context_title']),
      contextText: serializer.fromJson<String?>(json['context_text']),
      hasWordBank: serializer.fromJson<int>(json['has_word_bank']),
      requiresMedia: serializer.fromJson<int>(json['requires_media']),
      mediaStatus: serializer.fromJson<String>(json['media_status']),
      optionsJson: serializer.fromJson<String>(json['options_json']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String?>(id),
      'passage_id': serializer.toJson<String>(passageId),
      'sort_order': serializer.toJson<int>(sortOrder),
      'question_type': serializer.toJson<String>(questionType),
      'selection_mode': serializer.toJson<String>(selectionMode),
      'instruction': serializer.toJson<String>(instruction),
      'context_title': serializer.toJson<String?>(contextTitle),
      'context_text': serializer.toJson<String?>(contextText),
      'has_word_bank': serializer.toJson<int>(hasWordBank),
      'requires_media': serializer.toJson<int>(requiresMedia),
      'media_status': serializer.toJson<String>(mediaStatus),
      'options_json': serializer.toJson<String>(optionsJson),
    };
  }

  CachedReadingGroup copyWith({
    Value<String?> id = const Value.absent(),
    String? passageId,
    int? sortOrder,
    String? questionType,
    String? selectionMode,
    String? instruction,
    Value<String?> contextTitle = const Value.absent(),
    Value<String?> contextText = const Value.absent(),
    int? hasWordBank,
    int? requiresMedia,
    String? mediaStatus,
    String? optionsJson,
  }) => CachedReadingGroup(
    id: id.present ? id.value : this.id,
    passageId: passageId ?? this.passageId,
    sortOrder: sortOrder ?? this.sortOrder,
    questionType: questionType ?? this.questionType,
    selectionMode: selectionMode ?? this.selectionMode,
    instruction: instruction ?? this.instruction,
    contextTitle: contextTitle.present ? contextTitle.value : this.contextTitle,
    contextText: contextText.present ? contextText.value : this.contextText,
    hasWordBank: hasWordBank ?? this.hasWordBank,
    requiresMedia: requiresMedia ?? this.requiresMedia,
    mediaStatus: mediaStatus ?? this.mediaStatus,
    optionsJson: optionsJson ?? this.optionsJson,
  );
  CachedReadingGroup copyWithCompanion(CachedReadingGroupsCompanion data) {
    return CachedReadingGroup(
      id: data.id.present ? data.id.value : this.id,
      passageId: data.passageId.present ? data.passageId.value : this.passageId,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      questionType: data.questionType.present
          ? data.questionType.value
          : this.questionType,
      selectionMode: data.selectionMode.present
          ? data.selectionMode.value
          : this.selectionMode,
      instruction: data.instruction.present
          ? data.instruction.value
          : this.instruction,
      contextTitle: data.contextTitle.present
          ? data.contextTitle.value
          : this.contextTitle,
      contextText: data.contextText.present
          ? data.contextText.value
          : this.contextText,
      hasWordBank: data.hasWordBank.present
          ? data.hasWordBank.value
          : this.hasWordBank,
      requiresMedia: data.requiresMedia.present
          ? data.requiresMedia.value
          : this.requiresMedia,
      mediaStatus: data.mediaStatus.present
          ? data.mediaStatus.value
          : this.mediaStatus,
      optionsJson: data.optionsJson.present
          ? data.optionsJson.value
          : this.optionsJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedReadingGroup(')
          ..write('id: $id, ')
          ..write('passageId: $passageId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('questionType: $questionType, ')
          ..write('selectionMode: $selectionMode, ')
          ..write('instruction: $instruction, ')
          ..write('contextTitle: $contextTitle, ')
          ..write('contextText: $contextText, ')
          ..write('hasWordBank: $hasWordBank, ')
          ..write('requiresMedia: $requiresMedia, ')
          ..write('mediaStatus: $mediaStatus, ')
          ..write('optionsJson: $optionsJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    passageId,
    sortOrder,
    questionType,
    selectionMode,
    instruction,
    contextTitle,
    contextText,
    hasWordBank,
    requiresMedia,
    mediaStatus,
    optionsJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedReadingGroup &&
          other.id == this.id &&
          other.passageId == this.passageId &&
          other.sortOrder == this.sortOrder &&
          other.questionType == this.questionType &&
          other.selectionMode == this.selectionMode &&
          other.instruction == this.instruction &&
          other.contextTitle == this.contextTitle &&
          other.contextText == this.contextText &&
          other.hasWordBank == this.hasWordBank &&
          other.requiresMedia == this.requiresMedia &&
          other.mediaStatus == this.mediaStatus &&
          other.optionsJson == this.optionsJson);
}

class CachedReadingGroupsCompanion extends UpdateCompanion<CachedReadingGroup> {
  final Value<String?> id;
  final Value<String> passageId;
  final Value<int> sortOrder;
  final Value<String> questionType;
  final Value<String> selectionMode;
  final Value<String> instruction;
  final Value<String?> contextTitle;
  final Value<String?> contextText;
  final Value<int> hasWordBank;
  final Value<int> requiresMedia;
  final Value<String> mediaStatus;
  final Value<String> optionsJson;
  final Value<int> rowid;
  const CachedReadingGroupsCompanion({
    this.id = const Value.absent(),
    this.passageId = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.questionType = const Value.absent(),
    this.selectionMode = const Value.absent(),
    this.instruction = const Value.absent(),
    this.contextTitle = const Value.absent(),
    this.contextText = const Value.absent(),
    this.hasWordBank = const Value.absent(),
    this.requiresMedia = const Value.absent(),
    this.mediaStatus = const Value.absent(),
    this.optionsJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedReadingGroupsCompanion.insert({
    this.id = const Value.absent(),
    required String passageId,
    required int sortOrder,
    required String questionType,
    this.selectionMode = const Value.absent(),
    required String instruction,
    this.contextTitle = const Value.absent(),
    this.contextText = const Value.absent(),
    this.hasWordBank = const Value.absent(),
    this.requiresMedia = const Value.absent(),
    this.mediaStatus = const Value.absent(),
    this.optionsJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : passageId = Value(passageId),
       sortOrder = Value(sortOrder),
       questionType = Value(questionType),
       instruction = Value(instruction);
  static Insertable<CachedReadingGroup> custom({
    Expression<String>? id,
    Expression<String>? passageId,
    Expression<int>? sortOrder,
    Expression<String>? questionType,
    Expression<String>? selectionMode,
    Expression<String>? instruction,
    Expression<String>? contextTitle,
    Expression<String>? contextText,
    Expression<int>? hasWordBank,
    Expression<int>? requiresMedia,
    Expression<String>? mediaStatus,
    Expression<String>? optionsJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (passageId != null) 'passage_id': passageId,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (questionType != null) 'question_type': questionType,
      if (selectionMode != null) 'selection_mode': selectionMode,
      if (instruction != null) 'instruction': instruction,
      if (contextTitle != null) 'context_title': contextTitle,
      if (contextText != null) 'context_text': contextText,
      if (hasWordBank != null) 'has_word_bank': hasWordBank,
      if (requiresMedia != null) 'requires_media': requiresMedia,
      if (mediaStatus != null) 'media_status': mediaStatus,
      if (optionsJson != null) 'options_json': optionsJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedReadingGroupsCompanion copyWith({
    Value<String?>? id,
    Value<String>? passageId,
    Value<int>? sortOrder,
    Value<String>? questionType,
    Value<String>? selectionMode,
    Value<String>? instruction,
    Value<String?>? contextTitle,
    Value<String?>? contextText,
    Value<int>? hasWordBank,
    Value<int>? requiresMedia,
    Value<String>? mediaStatus,
    Value<String>? optionsJson,
    Value<int>? rowid,
  }) {
    return CachedReadingGroupsCompanion(
      id: id ?? this.id,
      passageId: passageId ?? this.passageId,
      sortOrder: sortOrder ?? this.sortOrder,
      questionType: questionType ?? this.questionType,
      selectionMode: selectionMode ?? this.selectionMode,
      instruction: instruction ?? this.instruction,
      contextTitle: contextTitle ?? this.contextTitle,
      contextText: contextText ?? this.contextText,
      hasWordBank: hasWordBank ?? this.hasWordBank,
      requiresMedia: requiresMedia ?? this.requiresMedia,
      mediaStatus: mediaStatus ?? this.mediaStatus,
      optionsJson: optionsJson ?? this.optionsJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (passageId.present) {
      map['passage_id'] = Variable<String>(passageId.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (questionType.present) {
      map['question_type'] = Variable<String>(questionType.value);
    }
    if (selectionMode.present) {
      map['selection_mode'] = Variable<String>(selectionMode.value);
    }
    if (instruction.present) {
      map['instruction'] = Variable<String>(instruction.value);
    }
    if (contextTitle.present) {
      map['context_title'] = Variable<String>(contextTitle.value);
    }
    if (contextText.present) {
      map['context_text'] = Variable<String>(contextText.value);
    }
    if (hasWordBank.present) {
      map['has_word_bank'] = Variable<int>(hasWordBank.value);
    }
    if (requiresMedia.present) {
      map['requires_media'] = Variable<int>(requiresMedia.value);
    }
    if (mediaStatus.present) {
      map['media_status'] = Variable<String>(mediaStatus.value);
    }
    if (optionsJson.present) {
      map['options_json'] = Variable<String>(optionsJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedReadingGroupsCompanion(')
          ..write('id: $id, ')
          ..write('passageId: $passageId, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('questionType: $questionType, ')
          ..write('selectionMode: $selectionMode, ')
          ..write('instruction: $instruction, ')
          ..write('contextTitle: $contextTitle, ')
          ..write('contextText: $contextText, ')
          ..write('hasWordBank: $hasWordBank, ')
          ..write('requiresMedia: $requiresMedia, ')
          ..write('mediaStatus: $mediaStatus, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class CachedReadingQuestions extends Table
    with TableInfo<CachedReadingQuestions, CachedReadingQuestion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  CachedReadingQuestions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY',
  );
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints:
        'NOT NULL REFERENCES cached_reading_groups(id) ON DELETE CASCADE',
  );
  static const VerificationMeta _questionNumberMeta = const VerificationMeta(
    'questionNumber',
  );
  late final GeneratedColumn<int> questionNumber = GeneratedColumn<int>(
    'question_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (question_number > 0)',
  );
  static const VerificationMeta _promptTextMeta = const VerificationMeta(
    'promptText',
  );
  late final GeneratedColumn<String> promptText = GeneratedColumn<String>(
    'prompt_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _optionsJsonMeta = const VerificationMeta(
    'optionsJson',
  );
  late final GeneratedColumn<String> optionsJson = GeneratedColumn<String>(
    'options_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _answerKeyJsonMeta = const VerificationMeta(
    'answerKeyJson',
  );
  late final GeneratedColumn<String> answerKeyJson = GeneratedColumn<String>(
    'answer_key_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT \'[]\'',
    defaultValue: const CustomExpression('\'[]\''),
  );
  static const VerificationMeta _explanationMeta = const VerificationMeta(
    'explanation',
  );
  late final GeneratedColumn<String> explanation = GeneratedColumn<String>(
    'explanation',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _cefrLevelMeta = const VerificationMeta(
    'cefrLevel',
  );
  late final GeneratedColumn<String> cefrLevel = GeneratedColumn<String>(
    'cefr_level',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (cefr_level IN (\'A1\', \'A2\', \'B1\', \'B2\', \'C1\', \'C2\'))',
  );
  static const VerificationMeta _difficultyEloMeta = const VerificationMeta(
    'difficultyElo',
  );
  late final GeneratedColumn<int> difficultyElo = GeneratedColumn<int>(
    'difficulty_elo',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (difficulty_elo BETWEEN 100 AND 3000)',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    groupId,
    questionNumber,
    promptText,
    optionsJson,
    answerKeyJson,
    explanation,
    cefrLevel,
    difficultyElo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_reading_questions';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedReadingQuestion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('question_number')) {
      context.handle(
        _questionNumberMeta,
        questionNumber.isAcceptableOrUnknown(
          data['question_number']!,
          _questionNumberMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_questionNumberMeta);
    }
    if (data.containsKey('prompt_text')) {
      context.handle(
        _promptTextMeta,
        promptText.isAcceptableOrUnknown(data['prompt_text']!, _promptTextMeta),
      );
    } else if (isInserting) {
      context.missing(_promptTextMeta);
    }
    if (data.containsKey('options_json')) {
      context.handle(
        _optionsJsonMeta,
        optionsJson.isAcceptableOrUnknown(
          data['options_json']!,
          _optionsJsonMeta,
        ),
      );
    }
    if (data.containsKey('answer_key_json')) {
      context.handle(
        _answerKeyJsonMeta,
        answerKeyJson.isAcceptableOrUnknown(
          data['answer_key_json']!,
          _answerKeyJsonMeta,
        ),
      );
    }
    if (data.containsKey('explanation')) {
      context.handle(
        _explanationMeta,
        explanation.isAcceptableOrUnknown(
          data['explanation']!,
          _explanationMeta,
        ),
      );
    }
    if (data.containsKey('cefr_level')) {
      context.handle(
        _cefrLevelMeta,
        cefrLevel.isAcceptableOrUnknown(data['cefr_level']!, _cefrLevelMeta),
      );
    } else if (isInserting) {
      context.missing(_cefrLevelMeta);
    }
    if (data.containsKey('difficulty_elo')) {
      context.handle(
        _difficultyEloMeta,
        difficultyElo.isAcceptableOrUnknown(
          data['difficulty_elo']!,
          _difficultyEloMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_difficultyEloMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedReadingQuestion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedReadingQuestion(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      ),
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      )!,
      questionNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}question_number'],
      )!,
      promptText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prompt_text'],
      )!,
      optionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}options_json'],
      ),
      answerKeyJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answer_key_json'],
      )!,
      explanation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}explanation'],
      ),
      cefrLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cefr_level'],
      )!,
      difficultyElo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}difficulty_elo'],
      )!,
    );
  }

  @override
  CachedReadingQuestions createAlias(String alias) {
    return CachedReadingQuestions(attachedDatabase, alias);
  }

  @override
  bool get dontWriteConstraints => true;
}

class CachedReadingQuestion extends DataClass
    implements Insertable<CachedReadingQuestion> {
  final String? id;
  final String groupId;
  final int questionNumber;
  final String promptText;
  final String? optionsJson;
  final String answerKeyJson;
  final String? explanation;
  final String cefrLevel;
  final int difficultyElo;
  const CachedReadingQuestion({
    this.id,
    required this.groupId,
    required this.questionNumber,
    required this.promptText,
    this.optionsJson,
    required this.answerKeyJson,
    this.explanation,
    required this.cefrLevel,
    required this.difficultyElo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (!nullToAbsent || id != null) {
      map['id'] = Variable<String>(id);
    }
    map['group_id'] = Variable<String>(groupId);
    map['question_number'] = Variable<int>(questionNumber);
    map['prompt_text'] = Variable<String>(promptText);
    if (!nullToAbsent || optionsJson != null) {
      map['options_json'] = Variable<String>(optionsJson);
    }
    map['answer_key_json'] = Variable<String>(answerKeyJson);
    if (!nullToAbsent || explanation != null) {
      map['explanation'] = Variable<String>(explanation);
    }
    map['cefr_level'] = Variable<String>(cefrLevel);
    map['difficulty_elo'] = Variable<int>(difficultyElo);
    return map;
  }

  CachedReadingQuestionsCompanion toCompanion(bool nullToAbsent) {
    return CachedReadingQuestionsCompanion(
      id: id == null && nullToAbsent ? const Value.absent() : Value(id),
      groupId: Value(groupId),
      questionNumber: Value(questionNumber),
      promptText: Value(promptText),
      optionsJson: optionsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(optionsJson),
      answerKeyJson: Value(answerKeyJson),
      explanation: explanation == null && nullToAbsent
          ? const Value.absent()
          : Value(explanation),
      cefrLevel: Value(cefrLevel),
      difficultyElo: Value(difficultyElo),
    );
  }

  factory CachedReadingQuestion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedReadingQuestion(
      id: serializer.fromJson<String?>(json['id']),
      groupId: serializer.fromJson<String>(json['group_id']),
      questionNumber: serializer.fromJson<int>(json['question_number']),
      promptText: serializer.fromJson<String>(json['prompt_text']),
      optionsJson: serializer.fromJson<String?>(json['options_json']),
      answerKeyJson: serializer.fromJson<String>(json['answer_key_json']),
      explanation: serializer.fromJson<String?>(json['explanation']),
      cefrLevel: serializer.fromJson<String>(json['cefr_level']),
      difficultyElo: serializer.fromJson<int>(json['difficulty_elo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String?>(id),
      'group_id': serializer.toJson<String>(groupId),
      'question_number': serializer.toJson<int>(questionNumber),
      'prompt_text': serializer.toJson<String>(promptText),
      'options_json': serializer.toJson<String?>(optionsJson),
      'answer_key_json': serializer.toJson<String>(answerKeyJson),
      'explanation': serializer.toJson<String?>(explanation),
      'cefr_level': serializer.toJson<String>(cefrLevel),
      'difficulty_elo': serializer.toJson<int>(difficultyElo),
    };
  }

  CachedReadingQuestion copyWith({
    Value<String?> id = const Value.absent(),
    String? groupId,
    int? questionNumber,
    String? promptText,
    Value<String?> optionsJson = const Value.absent(),
    String? answerKeyJson,
    Value<String?> explanation = const Value.absent(),
    String? cefrLevel,
    int? difficultyElo,
  }) => CachedReadingQuestion(
    id: id.present ? id.value : this.id,
    groupId: groupId ?? this.groupId,
    questionNumber: questionNumber ?? this.questionNumber,
    promptText: promptText ?? this.promptText,
    optionsJson: optionsJson.present ? optionsJson.value : this.optionsJson,
    answerKeyJson: answerKeyJson ?? this.answerKeyJson,
    explanation: explanation.present ? explanation.value : this.explanation,
    cefrLevel: cefrLevel ?? this.cefrLevel,
    difficultyElo: difficultyElo ?? this.difficultyElo,
  );
  CachedReadingQuestion copyWithCompanion(
    CachedReadingQuestionsCompanion data,
  ) {
    return CachedReadingQuestion(
      id: data.id.present ? data.id.value : this.id,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      questionNumber: data.questionNumber.present
          ? data.questionNumber.value
          : this.questionNumber,
      promptText: data.promptText.present
          ? data.promptText.value
          : this.promptText,
      optionsJson: data.optionsJson.present
          ? data.optionsJson.value
          : this.optionsJson,
      answerKeyJson: data.answerKeyJson.present
          ? data.answerKeyJson.value
          : this.answerKeyJson,
      explanation: data.explanation.present
          ? data.explanation.value
          : this.explanation,
      cefrLevel: data.cefrLevel.present ? data.cefrLevel.value : this.cefrLevel,
      difficultyElo: data.difficultyElo.present
          ? data.difficultyElo.value
          : this.difficultyElo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedReadingQuestion(')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('questionNumber: $questionNumber, ')
          ..write('promptText: $promptText, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('answerKeyJson: $answerKeyJson, ')
          ..write('explanation: $explanation, ')
          ..write('cefrLevel: $cefrLevel, ')
          ..write('difficultyElo: $difficultyElo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    groupId,
    questionNumber,
    promptText,
    optionsJson,
    answerKeyJson,
    explanation,
    cefrLevel,
    difficultyElo,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedReadingQuestion &&
          other.id == this.id &&
          other.groupId == this.groupId &&
          other.questionNumber == this.questionNumber &&
          other.promptText == this.promptText &&
          other.optionsJson == this.optionsJson &&
          other.answerKeyJson == this.answerKeyJson &&
          other.explanation == this.explanation &&
          other.cefrLevel == this.cefrLevel &&
          other.difficultyElo == this.difficultyElo);
}

class CachedReadingQuestionsCompanion
    extends UpdateCompanion<CachedReadingQuestion> {
  final Value<String?> id;
  final Value<String> groupId;
  final Value<int> questionNumber;
  final Value<String> promptText;
  final Value<String?> optionsJson;
  final Value<String> answerKeyJson;
  final Value<String?> explanation;
  final Value<String> cefrLevel;
  final Value<int> difficultyElo;
  final Value<int> rowid;
  const CachedReadingQuestionsCompanion({
    this.id = const Value.absent(),
    this.groupId = const Value.absent(),
    this.questionNumber = const Value.absent(),
    this.promptText = const Value.absent(),
    this.optionsJson = const Value.absent(),
    this.answerKeyJson = const Value.absent(),
    this.explanation = const Value.absent(),
    this.cefrLevel = const Value.absent(),
    this.difficultyElo = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedReadingQuestionsCompanion.insert({
    this.id = const Value.absent(),
    required String groupId,
    required int questionNumber,
    required String promptText,
    this.optionsJson = const Value.absent(),
    this.answerKeyJson = const Value.absent(),
    this.explanation = const Value.absent(),
    required String cefrLevel,
    required int difficultyElo,
    this.rowid = const Value.absent(),
  }) : groupId = Value(groupId),
       questionNumber = Value(questionNumber),
       promptText = Value(promptText),
       cefrLevel = Value(cefrLevel),
       difficultyElo = Value(difficultyElo);
  static Insertable<CachedReadingQuestion> custom({
    Expression<String>? id,
    Expression<String>? groupId,
    Expression<int>? questionNumber,
    Expression<String>? promptText,
    Expression<String>? optionsJson,
    Expression<String>? answerKeyJson,
    Expression<String>? explanation,
    Expression<String>? cefrLevel,
    Expression<int>? difficultyElo,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (groupId != null) 'group_id': groupId,
      if (questionNumber != null) 'question_number': questionNumber,
      if (promptText != null) 'prompt_text': promptText,
      if (optionsJson != null) 'options_json': optionsJson,
      if (answerKeyJson != null) 'answer_key_json': answerKeyJson,
      if (explanation != null) 'explanation': explanation,
      if (cefrLevel != null) 'cefr_level': cefrLevel,
      if (difficultyElo != null) 'difficulty_elo': difficultyElo,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedReadingQuestionsCompanion copyWith({
    Value<String?>? id,
    Value<String>? groupId,
    Value<int>? questionNumber,
    Value<String>? promptText,
    Value<String?>? optionsJson,
    Value<String>? answerKeyJson,
    Value<String?>? explanation,
    Value<String>? cefrLevel,
    Value<int>? difficultyElo,
    Value<int>? rowid,
  }) {
    return CachedReadingQuestionsCompanion(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      questionNumber: questionNumber ?? this.questionNumber,
      promptText: promptText ?? this.promptText,
      optionsJson: optionsJson ?? this.optionsJson,
      answerKeyJson: answerKeyJson ?? this.answerKeyJson,
      explanation: explanation ?? this.explanation,
      cefrLevel: cefrLevel ?? this.cefrLevel,
      difficultyElo: difficultyElo ?? this.difficultyElo,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (questionNumber.present) {
      map['question_number'] = Variable<int>(questionNumber.value);
    }
    if (promptText.present) {
      map['prompt_text'] = Variable<String>(promptText.value);
    }
    if (optionsJson.present) {
      map['options_json'] = Variable<String>(optionsJson.value);
    }
    if (answerKeyJson.present) {
      map['answer_key_json'] = Variable<String>(answerKeyJson.value);
    }
    if (explanation.present) {
      map['explanation'] = Variable<String>(explanation.value);
    }
    if (cefrLevel.present) {
      map['cefr_level'] = Variable<String>(cefrLevel.value);
    }
    if (difficultyElo.present) {
      map['difficulty_elo'] = Variable<int>(difficultyElo.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedReadingQuestionsCompanion(')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('questionNumber: $questionNumber, ')
          ..write('promptText: $promptText, ')
          ..write('optionsJson: $optionsJson, ')
          ..write('answerKeyJson: $answerKeyJson, ')
          ..write('explanation: $explanation, ')
          ..write('cefrLevel: $cefrLevel, ')
          ..write('difficultyElo: $difficultyElo, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final LocalUserProfile localUserProfile = LocalUserProfile(this);
  late final LocalVocabItems localVocabItems = LocalVocabItems(this);
  late final CachedKnowledgeNodes cachedKnowledgeNodes = CachedKnowledgeNodes(
    this,
  );
  late final CachedKnowledgePrerequisites cachedKnowledgePrerequisites =
      CachedKnowledgePrerequisites(this);
  late final LocalKnowledgeMastery localKnowledgeMastery =
      LocalKnowledgeMastery(this);
  late final CachedExercises cachedExercises = CachedExercises(this);
  late final LocalLessonSessions localLessonSessions = LocalLessonSessions(
    this,
  );
  late final LocalLessonSessionItems localLessonSessionItems =
      LocalLessonSessionItems(this);
  late final CachedQuests cachedQuests = CachedQuests(this);
  late final CachedLeagueSnapshot cachedLeagueSnapshot = CachedLeagueSnapshot(
    this,
  );
  late final LocalCrdtCounters localCrdtCounters = LocalCrdtCounters(this);
  late final OfflineMutationOutbox offlineMutationOutbox =
      OfflineMutationOutbox(this);
  late final CachedPresets cachedPresets = CachedPresets(this);
  late final CachedReadingPassages cachedReadingPassages =
      CachedReadingPassages(this);
  late final CachedReadingGroups cachedReadingGroups = CachedReadingGroups(
    this,
  );
  late final CachedReadingQuestions cachedReadingQuestions =
      CachedReadingQuestions(this);
  late final Index idxLocalVocabDue = Index(
    'idx_local_vocab_due',
    'CREATE INDEX IF NOT EXISTS idx_local_vocab_due ON local_vocab_items (user_id, next_review_at_ms)',
  );
  late final Index idxLocalVocabLeech = Index(
    'idx_local_vocab_leech',
    'CREATE INDEX IF NOT EXISTS idx_local_vocab_leech ON local_vocab_items (user_id, is_leech)',
  );
  late final Index idxLocalMasteryUser = Index(
    'idx_local_mastery_user',
    'CREATE INDEX IF NOT EXISTS idx_local_mastery_user ON local_knowledge_mastery (user_id, mastery)',
  );
  late final Index idxCachedExercisesTypeElo = Index(
    'idx_cached_exercises_type_elo',
    'CREATE INDEX IF NOT EXISTS idx_cached_exercises_type_elo ON cached_exercises (exercise_type, difficulty_elo)',
  );
  late final Index idxLocalLessonsUserState = Index(
    'idx_local_lessons_user_state',
    'CREATE INDEX IF NOT EXISTS idx_local_lessons_user_state ON local_lesson_sessions (user_id, state)',
  );
  late final Index idxOutboxPendingSchedule = Index(
    'idx_outbox_pending_schedule',
    'CREATE INDEX IF NOT EXISTS idx_outbox_pending_schedule ON offline_mutation_outbox (status, next_retry_at_ms, outbox_id)',
  );
  late final Index idxCachedReadingGroupsPassage = Index(
    'idx_cached_reading_groups_passage',
    'CREATE INDEX IF NOT EXISTS idx_cached_reading_groups_passage ON cached_reading_groups (passage_id, sort_order)',
  );
  late final Index idxCachedReadingQuestionsGroup = Index(
    'idx_cached_reading_questions_group',
    'CREATE INDEX IF NOT EXISTS idx_cached_reading_questions_group ON cached_reading_questions (group_id, question_number)',
  );
  late final Index idxLocalVocabUserLowerWord = Index(
    'idx_local_vocab_user_lower_word',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_local_vocab_user_lower_word ON local_vocab_items (user_id, LOWER(word))',
  );
  late final Index idxLocalVocabSyncStatus = Index(
    'idx_local_vocab_sync_status',
    'CREATE INDEX IF NOT EXISTS idx_local_vocab_sync_status ON local_vocab_items (user_id, sync_status)',
  );
  late final Index idxLocalLessonsUserStarted = Index(
    'idx_local_lessons_user_started',
    'CREATE INDEX IF NOT EXISTS idx_local_lessons_user_started ON local_lesson_sessions (user_id, started_at_ms DESC)',
  );
  late final Index idxCachedQuestsUserExpires = Index(
    'idx_cached_quests_user_expires',
    'CREATE INDEX IF NOT EXISTS idx_cached_quests_user_expires ON cached_quests (user_id, expires_at_ms)',
  );
  late final Index idxCachedReadingPassagesLevel = Index(
    'idx_cached_reading_passages_level',
    'CREATE INDEX IF NOT EXISTS idx_cached_reading_passages_level ON cached_reading_passages (cefr_level, primary_interest)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    localUserProfile,
    localVocabItems,
    cachedKnowledgeNodes,
    cachedKnowledgePrerequisites,
    localKnowledgeMastery,
    cachedExercises,
    localLessonSessions,
    localLessonSessionItems,
    cachedQuests,
    cachedLeagueSnapshot,
    localCrdtCounters,
    offlineMutationOutbox,
    cachedPresets,
    cachedReadingPassages,
    cachedReadingGroups,
    cachedReadingQuestions,
    idxLocalVocabDue,
    idxLocalVocabLeech,
    idxLocalMasteryUser,
    idxCachedExercisesTypeElo,
    idxLocalLessonsUserState,
    idxOutboxPendingSchedule,
    idxCachedReadingGroupsPassage,
    idxCachedReadingQuestionsGroup,
    idxLocalVocabUserLowerWord,
    idxLocalVocabSyncStatus,
    idxLocalLessonsUserStarted,
    idxCachedQuestsUserExpires,
    idxCachedReadingPassagesLevel,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'local_user_profile',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('local_vocab_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'cached_knowledge_nodes',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [
        TableUpdate('cached_knowledge_prerequisites', kind: UpdateKind.delete),
      ],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'cached_knowledge_nodes',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [
        TableUpdate('cached_knowledge_prerequisites', kind: UpdateKind.delete),
      ],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'local_user_profile',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('local_knowledge_mastery', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'cached_knowledge_nodes',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('local_knowledge_mastery', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'local_user_profile',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('local_lesson_sessions', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'local_lesson_sessions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [
        TableUpdate('local_lesson_session_items', kind: UpdateKind.delete),
      ],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'local_user_profile',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('cached_quests', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'local_user_profile',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('local_crdt_counters', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'cached_reading_passages',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('cached_reading_groups', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'cached_reading_groups',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [
        TableUpdate('cached_reading_questions', kind: UpdateKind.delete),
      ],
    ),
  ]);
}

typedef $LocalUserProfileCreateCompanionBuilder =
    LocalUserProfileCompanion Function({
      Value<String?> userId,
      required String email,
      required String displayName,
      Value<String> nativeLanguage,
      Value<String> targetLanguage,
      Value<String> currentLevel,
      Value<int> eloRating,
      Value<int> calibrationExercisesCompleted,
      Value<int> hearts,
      required int lastHeartRegenAtMs,
      Value<int> gems,
      Value<int> totalXp,
      Value<int> dailyXpEarned,
      Value<int> dailyGoalXp,
      Value<int> currentStreak,
      Value<int> longestStreak,
      Value<String?> lastActivityDate,
      Value<int> streakFreezes,
      Value<String> subscriptionTier,
      Value<String> preferredSrsMode,
      Value<String> preferredSessionMode,
      Value<String?> activePlacementSessionId,
      Value<String> interestsJson,
      required int updatedAtMs,
      Value<int> rowid,
    });
typedef $LocalUserProfileUpdateCompanionBuilder =
    LocalUserProfileCompanion Function({
      Value<String?> userId,
      Value<String> email,
      Value<String> displayName,
      Value<String> nativeLanguage,
      Value<String> targetLanguage,
      Value<String> currentLevel,
      Value<int> eloRating,
      Value<int> calibrationExercisesCompleted,
      Value<int> hearts,
      Value<int> lastHeartRegenAtMs,
      Value<int> gems,
      Value<int> totalXp,
      Value<int> dailyXpEarned,
      Value<int> dailyGoalXp,
      Value<int> currentStreak,
      Value<int> longestStreak,
      Value<String?> lastActivityDate,
      Value<int> streakFreezes,
      Value<String> subscriptionTier,
      Value<String> preferredSrsMode,
      Value<String> preferredSessionMode,
      Value<String?> activePlacementSessionId,
      Value<String> interestsJson,
      Value<int> updatedAtMs,
      Value<int> rowid,
    });

final class $LocalUserProfileReferences
    extends
        BaseReferences<_$AppDatabase, LocalUserProfile, LocalUserProfileData> {
  $LocalUserProfileReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<LocalVocabItems, List<LocalVocabItem>>
  _localVocabItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.localVocabItems,
    aliasName: 'local_user_profile__user_id__local_vocab_items__user_id',
  );

  $LocalVocabItemsProcessedTableManager get localVocabItemsRefs {
    final manager = $LocalVocabItemsTableManager(
      $_db,
      $_db.localVocabItems,
    ).filter((f) => f.userId.userId.sqlEquals($_itemColumn<String>('user_id')));

    final cache = $_typedResult.readTableOrNull(
      _localVocabItemsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    LocalKnowledgeMastery,
    List<LocalKnowledgeMasteryData>
  >
  _localKnowledgeMasteryRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.localKnowledgeMastery,
        aliasName:
            'local_user_profile__user_id__local_knowledge_mastery__user_id',
      );

  $LocalKnowledgeMasteryProcessedTableManager get localKnowledgeMasteryRefs {
    final manager = $LocalKnowledgeMasteryTableManager(
      $_db,
      $_db.localKnowledgeMastery,
    ).filter((f) => f.userId.userId.sqlEquals($_itemColumn<String>('user_id')));

    final cache = $_typedResult.readTableOrNull(
      _localKnowledgeMasteryRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<LocalLessonSessions, List<LocalLessonSession>>
  _localLessonSessionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.localLessonSessions,
        aliasName:
            'local_user_profile__user_id__local_lesson_sessions__user_id',
      );

  $LocalLessonSessionsProcessedTableManager get localLessonSessionsRefs {
    final manager = $LocalLessonSessionsTableManager(
      $_db,
      $_db.localLessonSessions,
    ).filter((f) => f.userId.userId.sqlEquals($_itemColumn<String>('user_id')));

    final cache = $_typedResult.readTableOrNull(
      _localLessonSessionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<CachedQuests, List<CachedQuest>>
  _cachedQuestsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.cachedQuests,
    aliasName: 'local_user_profile__user_id__cached_quests__user_id',
  );

  $CachedQuestsProcessedTableManager get cachedQuestsRefs {
    final manager = $CachedQuestsTableManager(
      $_db,
      $_db.cachedQuests,
    ).filter((f) => f.userId.userId.sqlEquals($_itemColumn<String>('user_id')));

    final cache = $_typedResult.readTableOrNull(_cachedQuestsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<LocalCrdtCounters, List<LocalCrdtCounter>>
  _localCrdtCountersRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.localCrdtCounters,
        aliasName: 'local_user_profile__user_id__local_crdt_counters__user_id',
      );

  $LocalCrdtCountersProcessedTableManager get localCrdtCountersRefs {
    final manager = $LocalCrdtCountersTableManager(
      $_db,
      $_db.localCrdtCounters,
    ).filter((f) => f.userId.userId.sqlEquals($_itemColumn<String>('user_id')));

    final cache = $_typedResult.readTableOrNull(
      _localCrdtCountersRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $LocalUserProfileFilterComposer
    extends Composer<_$AppDatabase, LocalUserProfile> {
  $LocalUserProfileFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nativeLanguage => $composableBuilder(
    column: $table.nativeLanguage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetLanguage => $composableBuilder(
    column: $table.targetLanguage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get currentLevel => $composableBuilder(
    column: $table.currentLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get eloRating => $composableBuilder(
    column: $table.eloRating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get calibrationExercisesCompleted => $composableBuilder(
    column: $table.calibrationExercisesCompleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hearts => $composableBuilder(
    column: $table.hearts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastHeartRegenAtMs => $composableBuilder(
    column: $table.lastHeartRegenAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get gems => $composableBuilder(
    column: $table.gems,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalXp => $composableBuilder(
    column: $table.totalXp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dailyXpEarned => $composableBuilder(
    column: $table.dailyXpEarned,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dailyGoalXp => $composableBuilder(
    column: $table.dailyGoalXp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentStreak => $composableBuilder(
    column: $table.currentStreak,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get longestStreak => $composableBuilder(
    column: $table.longestStreak,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastActivityDate => $composableBuilder(
    column: $table.lastActivityDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get streakFreezes => $composableBuilder(
    column: $table.streakFreezes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subscriptionTier => $composableBuilder(
    column: $table.subscriptionTier,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get preferredSrsMode => $composableBuilder(
    column: $table.preferredSrsMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get preferredSessionMode => $composableBuilder(
    column: $table.preferredSessionMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get activePlacementSessionId => $composableBuilder(
    column: $table.activePlacementSessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get interestsJson => $composableBuilder(
    column: $table.interestsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> localVocabItemsRefs(
    Expression<bool> Function($LocalVocabItemsFilterComposer f) f,
  ) {
    final $LocalVocabItemsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localVocabItems,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalVocabItemsFilterComposer(
            $db: $db,
            $table: $db.localVocabItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> localKnowledgeMasteryRefs(
    Expression<bool> Function($LocalKnowledgeMasteryFilterComposer f) f,
  ) {
    final $LocalKnowledgeMasteryFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localKnowledgeMastery,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalKnowledgeMasteryFilterComposer(
            $db: $db,
            $table: $db.localKnowledgeMastery,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> localLessonSessionsRefs(
    Expression<bool> Function($LocalLessonSessionsFilterComposer f) f,
  ) {
    final $LocalLessonSessionsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localLessonSessions,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalLessonSessionsFilterComposer(
            $db: $db,
            $table: $db.localLessonSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> cachedQuestsRefs(
    Expression<bool> Function($CachedQuestsFilterComposer f) f,
  ) {
    final $CachedQuestsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.cachedQuests,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedQuestsFilterComposer(
            $db: $db,
            $table: $db.cachedQuests,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> localCrdtCountersRefs(
    Expression<bool> Function($LocalCrdtCountersFilterComposer f) f,
  ) {
    final $LocalCrdtCountersFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localCrdtCounters,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalCrdtCountersFilterComposer(
            $db: $db,
            $table: $db.localCrdtCounters,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $LocalUserProfileOrderingComposer
    extends Composer<_$AppDatabase, LocalUserProfile> {
  $LocalUserProfileOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nativeLanguage => $composableBuilder(
    column: $table.nativeLanguage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetLanguage => $composableBuilder(
    column: $table.targetLanguage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get currentLevel => $composableBuilder(
    column: $table.currentLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get eloRating => $composableBuilder(
    column: $table.eloRating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get calibrationExercisesCompleted => $composableBuilder(
    column: $table.calibrationExercisesCompleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hearts => $composableBuilder(
    column: $table.hearts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastHeartRegenAtMs => $composableBuilder(
    column: $table.lastHeartRegenAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get gems => $composableBuilder(
    column: $table.gems,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalXp => $composableBuilder(
    column: $table.totalXp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dailyXpEarned => $composableBuilder(
    column: $table.dailyXpEarned,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dailyGoalXp => $composableBuilder(
    column: $table.dailyGoalXp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentStreak => $composableBuilder(
    column: $table.currentStreak,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get longestStreak => $composableBuilder(
    column: $table.longestStreak,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastActivityDate => $composableBuilder(
    column: $table.lastActivityDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get streakFreezes => $composableBuilder(
    column: $table.streakFreezes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subscriptionTier => $composableBuilder(
    column: $table.subscriptionTier,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get preferredSrsMode => $composableBuilder(
    column: $table.preferredSrsMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get preferredSessionMode => $composableBuilder(
    column: $table.preferredSessionMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activePlacementSessionId => $composableBuilder(
    column: $table.activePlacementSessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get interestsJson => $composableBuilder(
    column: $table.interestsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalUserProfileAnnotationComposer
    extends Composer<_$AppDatabase, LocalUserProfile> {
  $LocalUserProfileAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nativeLanguage => $composableBuilder(
    column: $table.nativeLanguage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetLanguage => $composableBuilder(
    column: $table.targetLanguage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get currentLevel => $composableBuilder(
    column: $table.currentLevel,
    builder: (column) => column,
  );

  GeneratedColumn<int> get eloRating =>
      $composableBuilder(column: $table.eloRating, builder: (column) => column);

  GeneratedColumn<int> get calibrationExercisesCompleted => $composableBuilder(
    column: $table.calibrationExercisesCompleted,
    builder: (column) => column,
  );

  GeneratedColumn<int> get hearts =>
      $composableBuilder(column: $table.hearts, builder: (column) => column);

  GeneratedColumn<int> get lastHeartRegenAtMs => $composableBuilder(
    column: $table.lastHeartRegenAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get gems =>
      $composableBuilder(column: $table.gems, builder: (column) => column);

  GeneratedColumn<int> get totalXp =>
      $composableBuilder(column: $table.totalXp, builder: (column) => column);

  GeneratedColumn<int> get dailyXpEarned => $composableBuilder(
    column: $table.dailyXpEarned,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dailyGoalXp => $composableBuilder(
    column: $table.dailyGoalXp,
    builder: (column) => column,
  );

  GeneratedColumn<int> get currentStreak => $composableBuilder(
    column: $table.currentStreak,
    builder: (column) => column,
  );

  GeneratedColumn<int> get longestStreak => $composableBuilder(
    column: $table.longestStreak,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastActivityDate => $composableBuilder(
    column: $table.lastActivityDate,
    builder: (column) => column,
  );

  GeneratedColumn<int> get streakFreezes => $composableBuilder(
    column: $table.streakFreezes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get subscriptionTier => $composableBuilder(
    column: $table.subscriptionTier,
    builder: (column) => column,
  );

  GeneratedColumn<String> get preferredSrsMode => $composableBuilder(
    column: $table.preferredSrsMode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get preferredSessionMode => $composableBuilder(
    column: $table.preferredSessionMode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get activePlacementSessionId => $composableBuilder(
    column: $table.activePlacementSessionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get interestsJson => $composableBuilder(
    column: $table.interestsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  Expression<T> localVocabItemsRefs<T extends Object>(
    Expression<T> Function($LocalVocabItemsAnnotationComposer a) f,
  ) {
    final $LocalVocabItemsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localVocabItems,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalVocabItemsAnnotationComposer(
            $db: $db,
            $table: $db.localVocabItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> localKnowledgeMasteryRefs<T extends Object>(
    Expression<T> Function($LocalKnowledgeMasteryAnnotationComposer a) f,
  ) {
    final $LocalKnowledgeMasteryAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localKnowledgeMastery,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalKnowledgeMasteryAnnotationComposer(
            $db: $db,
            $table: $db.localKnowledgeMastery,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> localLessonSessionsRefs<T extends Object>(
    Expression<T> Function($LocalLessonSessionsAnnotationComposer a) f,
  ) {
    final $LocalLessonSessionsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localLessonSessions,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalLessonSessionsAnnotationComposer(
            $db: $db,
            $table: $db.localLessonSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> cachedQuestsRefs<T extends Object>(
    Expression<T> Function($CachedQuestsAnnotationComposer a) f,
  ) {
    final $CachedQuestsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.cachedQuests,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedQuestsAnnotationComposer(
            $db: $db,
            $table: $db.cachedQuests,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> localCrdtCountersRefs<T extends Object>(
    Expression<T> Function($LocalCrdtCountersAnnotationComposer a) f,
  ) {
    final $LocalCrdtCountersAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localCrdtCounters,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalCrdtCountersAnnotationComposer(
            $db: $db,
            $table: $db.localCrdtCounters,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $LocalUserProfileTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          LocalUserProfile,
          LocalUserProfileData,
          $LocalUserProfileFilterComposer,
          $LocalUserProfileOrderingComposer,
          $LocalUserProfileAnnotationComposer,
          $LocalUserProfileCreateCompanionBuilder,
          $LocalUserProfileUpdateCompanionBuilder,
          (LocalUserProfileData, $LocalUserProfileReferences),
          LocalUserProfileData,
          PrefetchHooks Function({
            bool localVocabItemsRefs,
            bool localKnowledgeMasteryRefs,
            bool localLessonSessionsRefs,
            bool cachedQuestsRefs,
            bool localCrdtCountersRefs,
          })
        > {
  $LocalUserProfileTableManager(_$AppDatabase db, LocalUserProfile table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalUserProfileFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalUserProfileOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalUserProfileAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String?> userId = const Value.absent(),
                Value<String> email = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> nativeLanguage = const Value.absent(),
                Value<String> targetLanguage = const Value.absent(),
                Value<String> currentLevel = const Value.absent(),
                Value<int> eloRating = const Value.absent(),
                Value<int> calibrationExercisesCompleted = const Value.absent(),
                Value<int> hearts = const Value.absent(),
                Value<int> lastHeartRegenAtMs = const Value.absent(),
                Value<int> gems = const Value.absent(),
                Value<int> totalXp = const Value.absent(),
                Value<int> dailyXpEarned = const Value.absent(),
                Value<int> dailyGoalXp = const Value.absent(),
                Value<int> currentStreak = const Value.absent(),
                Value<int> longestStreak = const Value.absent(),
                Value<String?> lastActivityDate = const Value.absent(),
                Value<int> streakFreezes = const Value.absent(),
                Value<String> subscriptionTier = const Value.absent(),
                Value<String> preferredSrsMode = const Value.absent(),
                Value<String> preferredSessionMode = const Value.absent(),
                Value<String?> activePlacementSessionId = const Value.absent(),
                Value<String> interestsJson = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalUserProfileCompanion(
                userId: userId,
                email: email,
                displayName: displayName,
                nativeLanguage: nativeLanguage,
                targetLanguage: targetLanguage,
                currentLevel: currentLevel,
                eloRating: eloRating,
                calibrationExercisesCompleted: calibrationExercisesCompleted,
                hearts: hearts,
                lastHeartRegenAtMs: lastHeartRegenAtMs,
                gems: gems,
                totalXp: totalXp,
                dailyXpEarned: dailyXpEarned,
                dailyGoalXp: dailyGoalXp,
                currentStreak: currentStreak,
                longestStreak: longestStreak,
                lastActivityDate: lastActivityDate,
                streakFreezes: streakFreezes,
                subscriptionTier: subscriptionTier,
                preferredSrsMode: preferredSrsMode,
                preferredSessionMode: preferredSessionMode,
                activePlacementSessionId: activePlacementSessionId,
                interestsJson: interestsJson,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String?> userId = const Value.absent(),
                required String email,
                required String displayName,
                Value<String> nativeLanguage = const Value.absent(),
                Value<String> targetLanguage = const Value.absent(),
                Value<String> currentLevel = const Value.absent(),
                Value<int> eloRating = const Value.absent(),
                Value<int> calibrationExercisesCompleted = const Value.absent(),
                Value<int> hearts = const Value.absent(),
                required int lastHeartRegenAtMs,
                Value<int> gems = const Value.absent(),
                Value<int> totalXp = const Value.absent(),
                Value<int> dailyXpEarned = const Value.absent(),
                Value<int> dailyGoalXp = const Value.absent(),
                Value<int> currentStreak = const Value.absent(),
                Value<int> longestStreak = const Value.absent(),
                Value<String?> lastActivityDate = const Value.absent(),
                Value<int> streakFreezes = const Value.absent(),
                Value<String> subscriptionTier = const Value.absent(),
                Value<String> preferredSrsMode = const Value.absent(),
                Value<String> preferredSessionMode = const Value.absent(),
                Value<String?> activePlacementSessionId = const Value.absent(),
                Value<String> interestsJson = const Value.absent(),
                required int updatedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => LocalUserProfileCompanion.insert(
                userId: userId,
                email: email,
                displayName: displayName,
                nativeLanguage: nativeLanguage,
                targetLanguage: targetLanguage,
                currentLevel: currentLevel,
                eloRating: eloRating,
                calibrationExercisesCompleted: calibrationExercisesCompleted,
                hearts: hearts,
                lastHeartRegenAtMs: lastHeartRegenAtMs,
                gems: gems,
                totalXp: totalXp,
                dailyXpEarned: dailyXpEarned,
                dailyGoalXp: dailyGoalXp,
                currentStreak: currentStreak,
                longestStreak: longestStreak,
                lastActivityDate: lastActivityDate,
                streakFreezes: streakFreezes,
                subscriptionTier: subscriptionTier,
                preferredSrsMode: preferredSrsMode,
                preferredSessionMode: preferredSessionMode,
                activePlacementSessionId: activePlacementSessionId,
                interestsJson: interestsJson,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalUserProfile, LocalUserProfileData>(table),
                  $LocalUserProfileReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                localVocabItemsRefs = false,
                localKnowledgeMasteryRefs = false,
                localLessonSessionsRefs = false,
                cachedQuestsRefs = false,
                localCrdtCountersRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (localVocabItemsRefs) db.localVocabItems,
                    if (localKnowledgeMasteryRefs) db.localKnowledgeMastery,
                    if (localLessonSessionsRefs) db.localLessonSessions,
                    if (cachedQuestsRefs) db.cachedQuests,
                    if (localCrdtCountersRefs) db.localCrdtCounters,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (localVocabItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalUserProfileData,
                          LocalUserProfile,
                          LocalVocabItem,
                          LocalVocabItems
                        >(
                          currentTable: table,
                          referencedTable: $LocalUserProfileReferences
                              ._localVocabItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalUserProfileReferences(
                                db,
                                table,
                                p0,
                              ).localVocabItemsRefs,
                          currentColumn: 'user_id',
                          referencedColumn: 'user_id',
                          typedResults: items,
                        ),
                      if (localKnowledgeMasteryRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalUserProfileData,
                          LocalUserProfile,
                          LocalKnowledgeMasteryData,
                          LocalKnowledgeMastery
                        >(
                          currentTable: table,
                          referencedTable: $LocalUserProfileReferences
                              ._localKnowledgeMasteryRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalUserProfileReferences(
                                db,
                                table,
                                p0,
                              ).localKnowledgeMasteryRefs,
                          currentColumn: 'user_id',
                          referencedColumn: 'user_id',
                          typedResults: items,
                        ),
                      if (localLessonSessionsRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalUserProfileData,
                          LocalUserProfile,
                          LocalLessonSession,
                          LocalLessonSessions
                        >(
                          currentTable: table,
                          referencedTable: $LocalUserProfileReferences
                              ._localLessonSessionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalUserProfileReferences(
                                db,
                                table,
                                p0,
                              ).localLessonSessionsRefs,
                          currentColumn: 'user_id',
                          referencedColumn: 'user_id',
                          typedResults: items,
                        ),
                      if (cachedQuestsRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalUserProfileData,
                          LocalUserProfile,
                          CachedQuest,
                          CachedQuests
                        >(
                          currentTable: table,
                          referencedTable: $LocalUserProfileReferences
                              ._cachedQuestsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalUserProfileReferences(
                                db,
                                table,
                                p0,
                              ).cachedQuestsRefs,
                          currentColumn: 'user_id',
                          referencedColumn: 'user_id',
                          typedResults: items,
                        ),
                      if (localCrdtCountersRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalUserProfileData,
                          LocalUserProfile,
                          LocalCrdtCounter,
                          LocalCrdtCounters
                        >(
                          currentTable: table,
                          referencedTable: $LocalUserProfileReferences
                              ._localCrdtCountersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalUserProfileReferences(
                                db,
                                table,
                                p0,
                              ).localCrdtCountersRefs,
                          currentColumn: 'user_id',
                          referencedColumn: 'user_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $LocalUserProfileProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      LocalUserProfile,
      LocalUserProfileData,
      $LocalUserProfileFilterComposer,
      $LocalUserProfileOrderingComposer,
      $LocalUserProfileAnnotationComposer,
      $LocalUserProfileCreateCompanionBuilder,
      $LocalUserProfileUpdateCompanionBuilder,
      (LocalUserProfileData, $LocalUserProfileReferences),
      LocalUserProfileData,
      PrefetchHooks Function({
        bool localVocabItemsRefs,
        bool localKnowledgeMasteryRefs,
        bool localLessonSessionsRefs,
        bool cachedQuestsRefs,
        bool localCrdtCountersRefs,
      })
    >;
typedef $LocalVocabItemsCreateCompanionBuilder =
    LocalVocabItemsCompanion Function({
      Value<String?> id,
      required String userId,
      required String word,
      required String translation,
      Value<String?> contextSentence,
      Value<double> stability,
      Value<double> difficultyFsrs,
      Value<double> easinessFactor,
      Value<int> intervalDays,
      Value<int> repetition,
      Value<int> lapseCount,
      Value<int> consecutiveFailures,
      Value<int> isLeech,
      Value<int?> lastReviewedAtMs,
      required int nextReviewAtMs,
      required int updatedAtMs,
      Value<String> syncStatus,
      Value<int> rowid,
    });
typedef $LocalVocabItemsUpdateCompanionBuilder =
    LocalVocabItemsCompanion Function({
      Value<String?> id,
      Value<String> userId,
      Value<String> word,
      Value<String> translation,
      Value<String?> contextSentence,
      Value<double> stability,
      Value<double> difficultyFsrs,
      Value<double> easinessFactor,
      Value<int> intervalDays,
      Value<int> repetition,
      Value<int> lapseCount,
      Value<int> consecutiveFailures,
      Value<int> isLeech,
      Value<int?> lastReviewedAtMs,
      Value<int> nextReviewAtMs,
      Value<int> updatedAtMs,
      Value<String> syncStatus,
      Value<int> rowid,
    });

final class $LocalVocabItemsReferences
    extends BaseReferences<_$AppDatabase, LocalVocabItems, LocalVocabItem> {
  $LocalVocabItemsReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalUserProfile _userIdTable(_$AppDatabase db) => db.localUserProfile
      .createAlias('local_vocab_items__user_id__local_user_profile__user_id');

  $LocalUserProfileProcessedTableManager get userId {
    final $_column = $_itemColumn<String>('user_id')!;

    final manager = $LocalUserProfileTableManager(
      $_db,
      $_db.localUserProfile,
    ).filter((f) => f.userId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $LocalVocabItemsFilterComposer
    extends Composer<_$AppDatabase, LocalVocabItems> {
  $LocalVocabItemsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get word => $composableBuilder(
    column: $table.word,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get translation => $composableBuilder(
    column: $table.translation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contextSentence => $composableBuilder(
    column: $table.contextSentence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get stability => $composableBuilder(
    column: $table.stability,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get difficultyFsrs => $composableBuilder(
    column: $table.difficultyFsrs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get easinessFactor => $composableBuilder(
    column: $table.easinessFactor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get repetition => $composableBuilder(
    column: $table.repetition,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lapseCount => $composableBuilder(
    column: $table.lapseCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get consecutiveFailures => $composableBuilder(
    column: $table.consecutiveFailures,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isLeech => $composableBuilder(
    column: $table.isLeech,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastReviewedAtMs => $composableBuilder(
    column: $table.lastReviewedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextReviewAtMs => $composableBuilder(
    column: $table.nextReviewAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  $LocalUserProfileFilterComposer get userId {
    final $LocalUserProfileFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localUserProfile,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalUserProfileFilterComposer(
            $db: $db,
            $table: $db.localUserProfile,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalVocabItemsOrderingComposer
    extends Composer<_$AppDatabase, LocalVocabItems> {
  $LocalVocabItemsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get word => $composableBuilder(
    column: $table.word,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get translation => $composableBuilder(
    column: $table.translation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contextSentence => $composableBuilder(
    column: $table.contextSentence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get stability => $composableBuilder(
    column: $table.stability,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get difficultyFsrs => $composableBuilder(
    column: $table.difficultyFsrs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get easinessFactor => $composableBuilder(
    column: $table.easinessFactor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get repetition => $composableBuilder(
    column: $table.repetition,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lapseCount => $composableBuilder(
    column: $table.lapseCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get consecutiveFailures => $composableBuilder(
    column: $table.consecutiveFailures,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isLeech => $composableBuilder(
    column: $table.isLeech,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastReviewedAtMs => $composableBuilder(
    column: $table.lastReviewedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextReviewAtMs => $composableBuilder(
    column: $table.nextReviewAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalUserProfileOrderingComposer get userId {
    final $LocalUserProfileOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localUserProfile,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalUserProfileOrderingComposer(
            $db: $db,
            $table: $db.localUserProfile,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalVocabItemsAnnotationComposer
    extends Composer<_$AppDatabase, LocalVocabItems> {
  $LocalVocabItemsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get word =>
      $composableBuilder(column: $table.word, builder: (column) => column);

  GeneratedColumn<String> get translation => $composableBuilder(
    column: $table.translation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contextSentence => $composableBuilder(
    column: $table.contextSentence,
    builder: (column) => column,
  );

  GeneratedColumn<double> get stability =>
      $composableBuilder(column: $table.stability, builder: (column) => column);

  GeneratedColumn<double> get difficultyFsrs => $composableBuilder(
    column: $table.difficultyFsrs,
    builder: (column) => column,
  );

  GeneratedColumn<double> get easinessFactor => $composableBuilder(
    column: $table.easinessFactor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => column,
  );

  GeneratedColumn<int> get repetition => $composableBuilder(
    column: $table.repetition,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lapseCount => $composableBuilder(
    column: $table.lapseCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get consecutiveFailures => $composableBuilder(
    column: $table.consecutiveFailures,
    builder: (column) => column,
  );

  GeneratedColumn<int> get isLeech =>
      $composableBuilder(column: $table.isLeech, builder: (column) => column);

  GeneratedColumn<int> get lastReviewedAtMs => $composableBuilder(
    column: $table.lastReviewedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get nextReviewAtMs => $composableBuilder(
    column: $table.nextReviewAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  $LocalUserProfileAnnotationComposer get userId {
    final $LocalUserProfileAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localUserProfile,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalUserProfileAnnotationComposer(
            $db: $db,
            $table: $db.localUserProfile,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalVocabItemsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          LocalVocabItems,
          LocalVocabItem,
          $LocalVocabItemsFilterComposer,
          $LocalVocabItemsOrderingComposer,
          $LocalVocabItemsAnnotationComposer,
          $LocalVocabItemsCreateCompanionBuilder,
          $LocalVocabItemsUpdateCompanionBuilder,
          (LocalVocabItem, $LocalVocabItemsReferences),
          LocalVocabItem,
          PrefetchHooks Function({bool userId})
        > {
  $LocalVocabItemsTableManager(_$AppDatabase db, LocalVocabItems table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalVocabItemsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalVocabItemsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalVocabItemsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> word = const Value.absent(),
                Value<String> translation = const Value.absent(),
                Value<String?> contextSentence = const Value.absent(),
                Value<double> stability = const Value.absent(),
                Value<double> difficultyFsrs = const Value.absent(),
                Value<double> easinessFactor = const Value.absent(),
                Value<int> intervalDays = const Value.absent(),
                Value<int> repetition = const Value.absent(),
                Value<int> lapseCount = const Value.absent(),
                Value<int> consecutiveFailures = const Value.absent(),
                Value<int> isLeech = const Value.absent(),
                Value<int?> lastReviewedAtMs = const Value.absent(),
                Value<int> nextReviewAtMs = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalVocabItemsCompanion(
                id: id,
                userId: userId,
                word: word,
                translation: translation,
                contextSentence: contextSentence,
                stability: stability,
                difficultyFsrs: difficultyFsrs,
                easinessFactor: easinessFactor,
                intervalDays: intervalDays,
                repetition: repetition,
                lapseCount: lapseCount,
                consecutiveFailures: consecutiveFailures,
                isLeech: isLeech,
                lastReviewedAtMs: lastReviewedAtMs,
                nextReviewAtMs: nextReviewAtMs,
                updatedAtMs: updatedAtMs,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                required String userId,
                required String word,
                required String translation,
                Value<String?> contextSentence = const Value.absent(),
                Value<double> stability = const Value.absent(),
                Value<double> difficultyFsrs = const Value.absent(),
                Value<double> easinessFactor = const Value.absent(),
                Value<int> intervalDays = const Value.absent(),
                Value<int> repetition = const Value.absent(),
                Value<int> lapseCount = const Value.absent(),
                Value<int> consecutiveFailures = const Value.absent(),
                Value<int> isLeech = const Value.absent(),
                Value<int?> lastReviewedAtMs = const Value.absent(),
                required int nextReviewAtMs,
                required int updatedAtMs,
                Value<String> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalVocabItemsCompanion.insert(
                id: id,
                userId: userId,
                word: word,
                translation: translation,
                contextSentence: contextSentence,
                stability: stability,
                difficultyFsrs: difficultyFsrs,
                easinessFactor: easinessFactor,
                intervalDays: intervalDays,
                repetition: repetition,
                lapseCount: lapseCount,
                consecutiveFailures: consecutiveFailures,
                isLeech: isLeech,
                lastReviewedAtMs: lastReviewedAtMs,
                nextReviewAtMs: nextReviewAtMs,
                updatedAtMs: updatedAtMs,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalVocabItems, LocalVocabItem>(table),
                  $LocalVocabItemsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({userId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (userId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.userId,
                        referencedTable: $LocalVocabItemsReferences
                            ._userIdTable(db),
                        referencedColumn: $LocalVocabItemsReferences
                            ._userIdTable(db)
                            .userId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $LocalVocabItemsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      LocalVocabItems,
      LocalVocabItem,
      $LocalVocabItemsFilterComposer,
      $LocalVocabItemsOrderingComposer,
      $LocalVocabItemsAnnotationComposer,
      $LocalVocabItemsCreateCompanionBuilder,
      $LocalVocabItemsUpdateCompanionBuilder,
      (LocalVocabItem, $LocalVocabItemsReferences),
      LocalVocabItem,
      PrefetchHooks Function({bool userId})
    >;
typedef $CachedKnowledgeNodesCreateCompanionBuilder =
    CachedKnowledgeNodesCompanion Function({
      Value<String?> id,
      required String code,
      required String title,
      required String cefrLevel,
      required int updatedAtMs,
      Value<int> rowid,
    });
typedef $CachedKnowledgeNodesUpdateCompanionBuilder =
    CachedKnowledgeNodesCompanion Function({
      Value<String?> id,
      Value<String> code,
      Value<String> title,
      Value<String> cefrLevel,
      Value<int> updatedAtMs,
      Value<int> rowid,
    });

final class $CachedKnowledgeNodesReferences
    extends
        BaseReferences<
          _$AppDatabase,
          CachedKnowledgeNodes,
          CachedKnowledgeNode
        > {
  $CachedKnowledgeNodesReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<
    LocalKnowledgeMastery,
    List<LocalKnowledgeMasteryData>
  >
  _localKnowledgeMasteryRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.localKnowledgeMastery,
        aliasName:
            'cached_knowledge_nodes__id__local_knowledge_mastery__node_id',
      );

  $LocalKnowledgeMasteryProcessedTableManager get localKnowledgeMasteryRefs {
    final manager = $LocalKnowledgeMasteryTableManager(
      $_db,
      $_db.localKnowledgeMastery,
    ).filter((f) => f.nodeId.id.sqlEquals($_itemColumn<String>('id')));

    final cache = $_typedResult.readTableOrNull(
      _localKnowledgeMasteryRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $CachedKnowledgeNodesFilterComposer
    extends Composer<_$AppDatabase, CachedKnowledgeNodes> {
  $CachedKnowledgeNodesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cefrLevel => $composableBuilder(
    column: $table.cefrLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> localKnowledgeMasteryRefs(
    Expression<bool> Function($LocalKnowledgeMasteryFilterComposer f) f,
  ) {
    final $LocalKnowledgeMasteryFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localKnowledgeMastery,
      getReferencedColumn: (t) => t.nodeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalKnowledgeMasteryFilterComposer(
            $db: $db,
            $table: $db.localKnowledgeMastery,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $CachedKnowledgeNodesOrderingComposer
    extends Composer<_$AppDatabase, CachedKnowledgeNodes> {
  $CachedKnowledgeNodesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cefrLevel => $composableBuilder(
    column: $table.cefrLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $CachedKnowledgeNodesAnnotationComposer
    extends Composer<_$AppDatabase, CachedKnowledgeNodes> {
  $CachedKnowledgeNodesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get cefrLevel =>
      $composableBuilder(column: $table.cefrLevel, builder: (column) => column);

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  Expression<T> localKnowledgeMasteryRefs<T extends Object>(
    Expression<T> Function($LocalKnowledgeMasteryAnnotationComposer a) f,
  ) {
    final $LocalKnowledgeMasteryAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localKnowledgeMastery,
      getReferencedColumn: (t) => t.nodeId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalKnowledgeMasteryAnnotationComposer(
            $db: $db,
            $table: $db.localKnowledgeMastery,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $CachedKnowledgeNodesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          CachedKnowledgeNodes,
          CachedKnowledgeNode,
          $CachedKnowledgeNodesFilterComposer,
          $CachedKnowledgeNodesOrderingComposer,
          $CachedKnowledgeNodesAnnotationComposer,
          $CachedKnowledgeNodesCreateCompanionBuilder,
          $CachedKnowledgeNodesUpdateCompanionBuilder,
          (CachedKnowledgeNode, $CachedKnowledgeNodesReferences),
          CachedKnowledgeNode,
          PrefetchHooks Function({bool localKnowledgeMasteryRefs})
        > {
  $CachedKnowledgeNodesTableManager(
    _$AppDatabase db,
    CachedKnowledgeNodes table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CachedKnowledgeNodesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $CachedKnowledgeNodesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $CachedKnowledgeNodesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                Value<String> code = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> cefrLevel = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedKnowledgeNodesCompanion(
                id: id,
                code: code,
                title: title,
                cefrLevel: cefrLevel,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                required String code,
                required String title,
                required String cefrLevel,
                required int updatedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => CachedKnowledgeNodesCompanion.insert(
                id: id,
                code: code,
                title: title,
                cefrLevel: cefrLevel,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<CachedKnowledgeNodes, CachedKnowledgeNode>(table),
                  $CachedKnowledgeNodesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({localKnowledgeMasteryRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (localKnowledgeMasteryRefs) db.localKnowledgeMastery,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (localKnowledgeMasteryRefs)
                    await $_getPrefetchedDataByColumns<
                      CachedKnowledgeNode,
                      CachedKnowledgeNodes,
                      LocalKnowledgeMasteryData,
                      LocalKnowledgeMastery
                    >(
                      currentTable: table,
                      referencedTable: $CachedKnowledgeNodesReferences
                          ._localKnowledgeMasteryRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $CachedKnowledgeNodesReferences(
                            db,
                            table,
                            p0,
                          ).localKnowledgeMasteryRefs,
                      currentColumn: 'id',
                      referencedColumn: 'node_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $CachedKnowledgeNodesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      CachedKnowledgeNodes,
      CachedKnowledgeNode,
      $CachedKnowledgeNodesFilterComposer,
      $CachedKnowledgeNodesOrderingComposer,
      $CachedKnowledgeNodesAnnotationComposer,
      $CachedKnowledgeNodesCreateCompanionBuilder,
      $CachedKnowledgeNodesUpdateCompanionBuilder,
      (CachedKnowledgeNode, $CachedKnowledgeNodesReferences),
      CachedKnowledgeNode,
      PrefetchHooks Function({bool localKnowledgeMasteryRefs})
    >;
typedef $CachedKnowledgePrerequisitesCreateCompanionBuilder =
    CachedKnowledgePrerequisitesCompanion Function({
      required String nodeId,
      required String prerequisiteId,
      Value<int> rowid,
    });
typedef $CachedKnowledgePrerequisitesUpdateCompanionBuilder =
    CachedKnowledgePrerequisitesCompanion Function({
      Value<String> nodeId,
      Value<String> prerequisiteId,
      Value<int> rowid,
    });

final class $CachedKnowledgePrerequisitesReferences
    extends
        BaseReferences<
          _$AppDatabase,
          CachedKnowledgePrerequisites,
          CachedKnowledgePrerequisite
        > {
  $CachedKnowledgePrerequisitesReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static CachedKnowledgeNodes _nodeIdTable(_$AppDatabase db) =>
      db.cachedKnowledgeNodes.createAlias(
        'cached_knowledge_prerequisites__node_id__cached_knowledge_nodes__id',
      );

  $CachedKnowledgeNodesProcessedTableManager get nodeId {
    final $_column = $_itemColumn<String>('node_id')!;

    final manager = $CachedKnowledgeNodesTableManager(
      $_db,
      $_db.cachedKnowledgeNodes,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_nodeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static CachedKnowledgeNodes _prerequisiteIdTable(_$AppDatabase db) =>
      db.cachedKnowledgeNodes.createAlias(
        'cached_knowledge_prerequisites__prerequisite_id__cached_knowledge_nodes__id',
      );

  $CachedKnowledgeNodesProcessedTableManager get prerequisiteId {
    final $_column = $_itemColumn<String>('prerequisite_id')!;

    final manager = $CachedKnowledgeNodesTableManager(
      $_db,
      $_db.cachedKnowledgeNodes,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_prerequisiteIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $CachedKnowledgePrerequisitesFilterComposer
    extends Composer<_$AppDatabase, CachedKnowledgePrerequisites> {
  $CachedKnowledgePrerequisitesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $CachedKnowledgeNodesFilterComposer get nodeId {
    final $CachedKnowledgeNodesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nodeId,
      referencedTable: $db.cachedKnowledgeNodes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedKnowledgeNodesFilterComposer(
            $db: $db,
            $table: $db.cachedKnowledgeNodes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $CachedKnowledgeNodesFilterComposer get prerequisiteId {
    final $CachedKnowledgeNodesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.prerequisiteId,
      referencedTable: $db.cachedKnowledgeNodes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedKnowledgeNodesFilterComposer(
            $db: $db,
            $table: $db.cachedKnowledgeNodes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $CachedKnowledgePrerequisitesOrderingComposer
    extends Composer<_$AppDatabase, CachedKnowledgePrerequisites> {
  $CachedKnowledgePrerequisitesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $CachedKnowledgeNodesOrderingComposer get nodeId {
    final $CachedKnowledgeNodesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nodeId,
      referencedTable: $db.cachedKnowledgeNodes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedKnowledgeNodesOrderingComposer(
            $db: $db,
            $table: $db.cachedKnowledgeNodes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $CachedKnowledgeNodesOrderingComposer get prerequisiteId {
    final $CachedKnowledgeNodesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.prerequisiteId,
      referencedTable: $db.cachedKnowledgeNodes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedKnowledgeNodesOrderingComposer(
            $db: $db,
            $table: $db.cachedKnowledgeNodes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $CachedKnowledgePrerequisitesAnnotationComposer
    extends Composer<_$AppDatabase, CachedKnowledgePrerequisites> {
  $CachedKnowledgePrerequisitesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $CachedKnowledgeNodesAnnotationComposer get nodeId {
    final $CachedKnowledgeNodesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nodeId,
      referencedTable: $db.cachedKnowledgeNodes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedKnowledgeNodesAnnotationComposer(
            $db: $db,
            $table: $db.cachedKnowledgeNodes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $CachedKnowledgeNodesAnnotationComposer get prerequisiteId {
    final $CachedKnowledgeNodesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.prerequisiteId,
      referencedTable: $db.cachedKnowledgeNodes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedKnowledgeNodesAnnotationComposer(
            $db: $db,
            $table: $db.cachedKnowledgeNodes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $CachedKnowledgePrerequisitesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          CachedKnowledgePrerequisites,
          CachedKnowledgePrerequisite,
          $CachedKnowledgePrerequisitesFilterComposer,
          $CachedKnowledgePrerequisitesOrderingComposer,
          $CachedKnowledgePrerequisitesAnnotationComposer,
          $CachedKnowledgePrerequisitesCreateCompanionBuilder,
          $CachedKnowledgePrerequisitesUpdateCompanionBuilder,
          (
            CachedKnowledgePrerequisite,
            $CachedKnowledgePrerequisitesReferences,
          ),
          CachedKnowledgePrerequisite,
          PrefetchHooks Function({bool nodeId, bool prerequisiteId})
        > {
  $CachedKnowledgePrerequisitesTableManager(
    _$AppDatabase db,
    CachedKnowledgePrerequisites table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CachedKnowledgePrerequisitesFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $CachedKnowledgePrerequisitesOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $CachedKnowledgePrerequisitesAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> nodeId = const Value.absent(),
                Value<String> prerequisiteId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedKnowledgePrerequisitesCompanion(
                nodeId: nodeId,
                prerequisiteId: prerequisiteId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String nodeId,
                required String prerequisiteId,
                Value<int> rowid = const Value.absent(),
              }) => CachedKnowledgePrerequisitesCompanion.insert(
                nodeId: nodeId,
                prerequisiteId: prerequisiteId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    CachedKnowledgePrerequisites,
                    CachedKnowledgePrerequisite
                  >(table),
                  $CachedKnowledgePrerequisitesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({nodeId = false, prerequisiteId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (nodeId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.nodeId,
                        referencedTable: $CachedKnowledgePrerequisitesReferences
                            ._nodeIdTable(db),
                        referencedColumn:
                            $CachedKnowledgePrerequisitesReferences
                                ._nodeIdTable(db)
                                .id,
                      ) as T;
                    }
                    if (prerequisiteId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.prerequisiteId,
                        referencedTable: $CachedKnowledgePrerequisitesReferences
                            ._prerequisiteIdTable(db),
                        referencedColumn:
                            $CachedKnowledgePrerequisitesReferences
                                ._prerequisiteIdTable(db)
                                .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $CachedKnowledgePrerequisitesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      CachedKnowledgePrerequisites,
      CachedKnowledgePrerequisite,
      $CachedKnowledgePrerequisitesFilterComposer,
      $CachedKnowledgePrerequisitesOrderingComposer,
      $CachedKnowledgePrerequisitesAnnotationComposer,
      $CachedKnowledgePrerequisitesCreateCompanionBuilder,
      $CachedKnowledgePrerequisitesUpdateCompanionBuilder,
      (CachedKnowledgePrerequisite, $CachedKnowledgePrerequisitesReferences),
      CachedKnowledgePrerequisite,
      PrefetchHooks Function({bool nodeId, bool prerequisiteId})
    >;
typedef $LocalKnowledgeMasteryCreateCompanionBuilder =
    LocalKnowledgeMasteryCompanion Function({
      required String userId,
      required String nodeId,
      Value<double> mastery,
      required int updatedAtMs,
      Value<String> syncStatus,
      Value<int> rowid,
    });
typedef $LocalKnowledgeMasteryUpdateCompanionBuilder =
    LocalKnowledgeMasteryCompanion Function({
      Value<String> userId,
      Value<String> nodeId,
      Value<double> mastery,
      Value<int> updatedAtMs,
      Value<String> syncStatus,
      Value<int> rowid,
    });

final class $LocalKnowledgeMasteryReferences
    extends
        BaseReferences<
          _$AppDatabase,
          LocalKnowledgeMastery,
          LocalKnowledgeMasteryData
        > {
  $LocalKnowledgeMasteryReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static LocalUserProfile _userIdTable(_$AppDatabase db) =>
      db.localUserProfile.createAlias(
        'local_knowledge_mastery__user_id__local_user_profile__user_id',
      );

  $LocalUserProfileProcessedTableManager get userId {
    final $_column = $_itemColumn<String>('user_id')!;

    final manager = $LocalUserProfileTableManager(
      $_db,
      $_db.localUserProfile,
    ).filter((f) => f.userId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static CachedKnowledgeNodes _nodeIdTable(_$AppDatabase db) =>
      db.cachedKnowledgeNodes.createAlias(
        'local_knowledge_mastery__node_id__cached_knowledge_nodes__id',
      );

  $CachedKnowledgeNodesProcessedTableManager get nodeId {
    final $_column = $_itemColumn<String>('node_id')!;

    final manager = $CachedKnowledgeNodesTableManager(
      $_db,
      $_db.cachedKnowledgeNodes,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_nodeIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $LocalKnowledgeMasteryFilterComposer
    extends Composer<_$AppDatabase, LocalKnowledgeMastery> {
  $LocalKnowledgeMasteryFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<double> get mastery => $composableBuilder(
    column: $table.mastery,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  $LocalUserProfileFilterComposer get userId {
    final $LocalUserProfileFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localUserProfile,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalUserProfileFilterComposer(
            $db: $db,
            $table: $db.localUserProfile,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $CachedKnowledgeNodesFilterComposer get nodeId {
    final $CachedKnowledgeNodesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nodeId,
      referencedTable: $db.cachedKnowledgeNodes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedKnowledgeNodesFilterComposer(
            $db: $db,
            $table: $db.cachedKnowledgeNodes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalKnowledgeMasteryOrderingComposer
    extends Composer<_$AppDatabase, LocalKnowledgeMastery> {
  $LocalKnowledgeMasteryOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<double> get mastery => $composableBuilder(
    column: $table.mastery,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalUserProfileOrderingComposer get userId {
    final $LocalUserProfileOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localUserProfile,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalUserProfileOrderingComposer(
            $db: $db,
            $table: $db.localUserProfile,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $CachedKnowledgeNodesOrderingComposer get nodeId {
    final $CachedKnowledgeNodesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nodeId,
      referencedTable: $db.cachedKnowledgeNodes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedKnowledgeNodesOrderingComposer(
            $db: $db,
            $table: $db.cachedKnowledgeNodes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalKnowledgeMasteryAnnotationComposer
    extends Composer<_$AppDatabase, LocalKnowledgeMastery> {
  $LocalKnowledgeMasteryAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<double> get mastery =>
      $composableBuilder(column: $table.mastery, builder: (column) => column);

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  $LocalUserProfileAnnotationComposer get userId {
    final $LocalUserProfileAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localUserProfile,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalUserProfileAnnotationComposer(
            $db: $db,
            $table: $db.localUserProfile,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $CachedKnowledgeNodesAnnotationComposer get nodeId {
    final $CachedKnowledgeNodesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.nodeId,
      referencedTable: $db.cachedKnowledgeNodes,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedKnowledgeNodesAnnotationComposer(
            $db: $db,
            $table: $db.cachedKnowledgeNodes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalKnowledgeMasteryTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          LocalKnowledgeMastery,
          LocalKnowledgeMasteryData,
          $LocalKnowledgeMasteryFilterComposer,
          $LocalKnowledgeMasteryOrderingComposer,
          $LocalKnowledgeMasteryAnnotationComposer,
          $LocalKnowledgeMasteryCreateCompanionBuilder,
          $LocalKnowledgeMasteryUpdateCompanionBuilder,
          (LocalKnowledgeMasteryData, $LocalKnowledgeMasteryReferences),
          LocalKnowledgeMasteryData,
          PrefetchHooks Function({bool userId, bool nodeId})
        > {
  $LocalKnowledgeMasteryTableManager(
    _$AppDatabase db,
    LocalKnowledgeMastery table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalKnowledgeMasteryFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalKnowledgeMasteryOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalKnowledgeMasteryAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> userId = const Value.absent(),
                Value<String> nodeId = const Value.absent(),
                Value<double> mastery = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalKnowledgeMasteryCompanion(
                userId: userId,
                nodeId: nodeId,
                mastery: mastery,
                updatedAtMs: updatedAtMs,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String userId,
                required String nodeId,
                Value<double> mastery = const Value.absent(),
                required int updatedAtMs,
                Value<String> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalKnowledgeMasteryCompanion.insert(
                userId: userId,
                nodeId: nodeId,
                mastery: mastery,
                updatedAtMs: updatedAtMs,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalKnowledgeMastery, LocalKnowledgeMasteryData>(
                    table,
                  ),
                  $LocalKnowledgeMasteryReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({userId = false, nodeId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (userId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.userId,
                        referencedTable: $LocalKnowledgeMasteryReferences
                            ._userIdTable(db),
                        referencedColumn: $LocalKnowledgeMasteryReferences
                            ._userIdTable(db)
                            .userId,
                      ) as T;
                    }
                    if (nodeId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.nodeId,
                        referencedTable: $LocalKnowledgeMasteryReferences
                            ._nodeIdTable(db),
                        referencedColumn: $LocalKnowledgeMasteryReferences
                            ._nodeIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $LocalKnowledgeMasteryProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      LocalKnowledgeMastery,
      LocalKnowledgeMasteryData,
      $LocalKnowledgeMasteryFilterComposer,
      $LocalKnowledgeMasteryOrderingComposer,
      $LocalKnowledgeMasteryAnnotationComposer,
      $LocalKnowledgeMasteryCreateCompanionBuilder,
      $LocalKnowledgeMasteryUpdateCompanionBuilder,
      (LocalKnowledgeMasteryData, $LocalKnowledgeMasteryReferences),
      LocalKnowledgeMasteryData,
      PrefetchHooks Function({bool userId, bool nodeId})
    >;
typedef $CachedExercisesCreateCompanionBuilder =
    CachedExercisesCompanion Function({
      Value<String?> id,
      required String exerciseType,
      required String topic,
      required String question,
      Value<String> correctAnswer,
      Value<String> acceptableAnswersJson,
      Value<String> distractorsJson,
      Value<String> optionsJson,
      Value<String?> matchingPairsJson,
      Value<String?> audioText,
      Value<String?> explanation,
      Value<String> selectionMode,
      required int difficultyElo,
      required String cefrLevel,
      required int updatedAtMs,
      Value<int> rowid,
    });
typedef $CachedExercisesUpdateCompanionBuilder =
    CachedExercisesCompanion Function({
      Value<String?> id,
      Value<String> exerciseType,
      Value<String> topic,
      Value<String> question,
      Value<String> correctAnswer,
      Value<String> acceptableAnswersJson,
      Value<String> distractorsJson,
      Value<String> optionsJson,
      Value<String?> matchingPairsJson,
      Value<String?> audioText,
      Value<String?> explanation,
      Value<String> selectionMode,
      Value<int> difficultyElo,
      Value<String> cefrLevel,
      Value<int> updatedAtMs,
      Value<int> rowid,
    });

final class $CachedExercisesReferences
    extends BaseReferences<_$AppDatabase, CachedExercises, CachedExercise> {
  $CachedExercisesReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<
    LocalLessonSessionItems,
    List<LocalLessonSessionItem>
  >
  _localLessonSessionItemsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.localLessonSessionItems,
        aliasName:
            'cached_exercises__id__local_lesson_session_items__exercise_id',
      );

  $LocalLessonSessionItemsProcessedTableManager
  get localLessonSessionItemsRefs {
    final manager = $LocalLessonSessionItemsTableManager(
      $_db,
      $_db.localLessonSessionItems,
    ).filter((f) => f.exerciseId.id.sqlEquals($_itemColumn<String>('id')));

    final cache = $_typedResult.readTableOrNull(
      _localLessonSessionItemsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $CachedExercisesFilterComposer
    extends Composer<_$AppDatabase, CachedExercises> {
  $CachedExercisesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exerciseType => $composableBuilder(
    column: $table.exerciseType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get topic => $composableBuilder(
    column: $table.topic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get correctAnswer => $composableBuilder(
    column: $table.correctAnswer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get acceptableAnswersJson => $composableBuilder(
    column: $table.acceptableAnswersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get distractorsJson => $composableBuilder(
    column: $table.distractorsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get matchingPairsJson => $composableBuilder(
    column: $table.matchingPairsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get audioText => $composableBuilder(
    column: $table.audioText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get selectionMode => $composableBuilder(
    column: $table.selectionMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get difficultyElo => $composableBuilder(
    column: $table.difficultyElo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cefrLevel => $composableBuilder(
    column: $table.cefrLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> localLessonSessionItemsRefs(
    Expression<bool> Function($LocalLessonSessionItemsFilterComposer f) f,
  ) {
    final $LocalLessonSessionItemsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localLessonSessionItems,
      getReferencedColumn: (t) => t.exerciseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalLessonSessionItemsFilterComposer(
            $db: $db,
            $table: $db.localLessonSessionItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $CachedExercisesOrderingComposer
    extends Composer<_$AppDatabase, CachedExercises> {
  $CachedExercisesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exerciseType => $composableBuilder(
    column: $table.exerciseType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get topic => $composableBuilder(
    column: $table.topic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get correctAnswer => $composableBuilder(
    column: $table.correctAnswer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get acceptableAnswersJson => $composableBuilder(
    column: $table.acceptableAnswersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get distractorsJson => $composableBuilder(
    column: $table.distractorsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get matchingPairsJson => $composableBuilder(
    column: $table.matchingPairsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get audioText => $composableBuilder(
    column: $table.audioText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get selectionMode => $composableBuilder(
    column: $table.selectionMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get difficultyElo => $composableBuilder(
    column: $table.difficultyElo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cefrLevel => $composableBuilder(
    column: $table.cefrLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $CachedExercisesAnnotationComposer
    extends Composer<_$AppDatabase, CachedExercises> {
  $CachedExercisesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get exerciseType => $composableBuilder(
    column: $table.exerciseType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get topic =>
      $composableBuilder(column: $table.topic, builder: (column) => column);

  GeneratedColumn<String> get question =>
      $composableBuilder(column: $table.question, builder: (column) => column);

  GeneratedColumn<String> get correctAnswer => $composableBuilder(
    column: $table.correctAnswer,
    builder: (column) => column,
  );

  GeneratedColumn<String> get acceptableAnswersJson => $composableBuilder(
    column: $table.acceptableAnswersJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get distractorsJson => $composableBuilder(
    column: $table.distractorsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get matchingPairsJson => $composableBuilder(
    column: $table.matchingPairsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get audioText =>
      $composableBuilder(column: $table.audioText, builder: (column) => column);

  GeneratedColumn<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get selectionMode => $composableBuilder(
    column: $table.selectionMode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get difficultyElo => $composableBuilder(
    column: $table.difficultyElo,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cefrLevel =>
      $composableBuilder(column: $table.cefrLevel, builder: (column) => column);

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  Expression<T> localLessonSessionItemsRefs<T extends Object>(
    Expression<T> Function($LocalLessonSessionItemsAnnotationComposer a) f,
  ) {
    final $LocalLessonSessionItemsAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.localLessonSessionItems,
          getReferencedColumn: (t) => t.exerciseId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $LocalLessonSessionItemsAnnotationComposer(
                $db: $db,
                $table: $db.localLessonSessionItems,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $CachedExercisesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          CachedExercises,
          CachedExercise,
          $CachedExercisesFilterComposer,
          $CachedExercisesOrderingComposer,
          $CachedExercisesAnnotationComposer,
          $CachedExercisesCreateCompanionBuilder,
          $CachedExercisesUpdateCompanionBuilder,
          (CachedExercise, $CachedExercisesReferences),
          CachedExercise,
          PrefetchHooks Function({bool localLessonSessionItemsRefs})
        > {
  $CachedExercisesTableManager(_$AppDatabase db, CachedExercises table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CachedExercisesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $CachedExercisesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $CachedExercisesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                Value<String> exerciseType = const Value.absent(),
                Value<String> topic = const Value.absent(),
                Value<String> question = const Value.absent(),
                Value<String> correctAnswer = const Value.absent(),
                Value<String> acceptableAnswersJson = const Value.absent(),
                Value<String> distractorsJson = const Value.absent(),
                Value<String> optionsJson = const Value.absent(),
                Value<String?> matchingPairsJson = const Value.absent(),
                Value<String?> audioText = const Value.absent(),
                Value<String?> explanation = const Value.absent(),
                Value<String> selectionMode = const Value.absent(),
                Value<int> difficultyElo = const Value.absent(),
                Value<String> cefrLevel = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedExercisesCompanion(
                id: id,
                exerciseType: exerciseType,
                topic: topic,
                question: question,
                correctAnswer: correctAnswer,
                acceptableAnswersJson: acceptableAnswersJson,
                distractorsJson: distractorsJson,
                optionsJson: optionsJson,
                matchingPairsJson: matchingPairsJson,
                audioText: audioText,
                explanation: explanation,
                selectionMode: selectionMode,
                difficultyElo: difficultyElo,
                cefrLevel: cefrLevel,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                required String exerciseType,
                required String topic,
                required String question,
                Value<String> correctAnswer = const Value.absent(),
                Value<String> acceptableAnswersJson = const Value.absent(),
                Value<String> distractorsJson = const Value.absent(),
                Value<String> optionsJson = const Value.absent(),
                Value<String?> matchingPairsJson = const Value.absent(),
                Value<String?> audioText = const Value.absent(),
                Value<String?> explanation = const Value.absent(),
                Value<String> selectionMode = const Value.absent(),
                required int difficultyElo,
                required String cefrLevel,
                required int updatedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => CachedExercisesCompanion.insert(
                id: id,
                exerciseType: exerciseType,
                topic: topic,
                question: question,
                correctAnswer: correctAnswer,
                acceptableAnswersJson: acceptableAnswersJson,
                distractorsJson: distractorsJson,
                optionsJson: optionsJson,
                matchingPairsJson: matchingPairsJson,
                audioText: audioText,
                explanation: explanation,
                selectionMode: selectionMode,
                difficultyElo: difficultyElo,
                cefrLevel: cefrLevel,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<CachedExercises, CachedExercise>(table),
                  $CachedExercisesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({localLessonSessionItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (localLessonSessionItemsRefs) db.localLessonSessionItems,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (localLessonSessionItemsRefs)
                    await $_getPrefetchedDataByColumns<
                      CachedExercise,
                      CachedExercises,
                      LocalLessonSessionItem,
                      LocalLessonSessionItems
                    >(
                      currentTable: table,
                      referencedTable: $CachedExercisesReferences
                          ._localLessonSessionItemsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $CachedExercisesReferences(
                            db,
                            table,
                            p0,
                          ).localLessonSessionItemsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'exercise_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $CachedExercisesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      CachedExercises,
      CachedExercise,
      $CachedExercisesFilterComposer,
      $CachedExercisesOrderingComposer,
      $CachedExercisesAnnotationComposer,
      $CachedExercisesCreateCompanionBuilder,
      $CachedExercisesUpdateCompanionBuilder,
      (CachedExercise, $CachedExercisesReferences),
      CachedExercise,
      PrefetchHooks Function({bool localLessonSessionItemsRefs})
    >;
typedef $LocalLessonSessionsCreateCompanionBuilder =
    LocalLessonSessionsCompanion Function({
      Value<String?> id,
      required String userId,
      required String state,
      Value<int> currentIndex,
      Value<int> remainingHearts,
      Value<int> comboStreak,
      Value<int> correctCount,
      Value<int> hasUsedSilenceForgiveness,
      Value<int?> freezeExpiresAtMs,
      Value<double> accuracyRatio,
      Value<int> xpEarned,
      Value<int> heartsLost,
      required int startedAtMs,
      Value<int?> completedAtMs,
      Value<String> syncStatus,
      Value<int> rowid,
    });
typedef $LocalLessonSessionsUpdateCompanionBuilder =
    LocalLessonSessionsCompanion Function({
      Value<String?> id,
      Value<String> userId,
      Value<String> state,
      Value<int> currentIndex,
      Value<int> remainingHearts,
      Value<int> comboStreak,
      Value<int> correctCount,
      Value<int> hasUsedSilenceForgiveness,
      Value<int?> freezeExpiresAtMs,
      Value<double> accuracyRatio,
      Value<int> xpEarned,
      Value<int> heartsLost,
      Value<int> startedAtMs,
      Value<int?> completedAtMs,
      Value<String> syncStatus,
      Value<int> rowid,
    });

final class $LocalLessonSessionsReferences
    extends
        BaseReferences<_$AppDatabase, LocalLessonSessions, LocalLessonSession> {
  $LocalLessonSessionsReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static LocalUserProfile _userIdTable(_$AppDatabase db) =>
      db.localUserProfile.createAlias(
        'local_lesson_sessions__user_id__local_user_profile__user_id',
      );

  $LocalUserProfileProcessedTableManager get userId {
    final $_column = $_itemColumn<String>('user_id')!;

    final manager = $LocalUserProfileTableManager(
      $_db,
      $_db.localUserProfile,
    ).filter((f) => f.userId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    LocalLessonSessionItems,
    List<LocalLessonSessionItem>
  >
  _localLessonSessionItemsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.localLessonSessionItems,
        aliasName:
            'local_lesson_sessions__id__local_lesson_session_items__lesson_id',
      );

  $LocalLessonSessionItemsProcessedTableManager
  get localLessonSessionItemsRefs {
    final manager = $LocalLessonSessionItemsTableManager(
      $_db,
      $_db.localLessonSessionItems,
    ).filter((f) => f.lessonId.id.sqlEquals($_itemColumn<String>('id')));

    final cache = $_typedResult.readTableOrNull(
      _localLessonSessionItemsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $LocalLessonSessionsFilterComposer
    extends Composer<_$AppDatabase, LocalLessonSessions> {
  $LocalLessonSessionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentIndex => $composableBuilder(
    column: $table.currentIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remainingHearts => $composableBuilder(
    column: $table.remainingHearts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get comboStreak => $composableBuilder(
    column: $table.comboStreak,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get correctCount => $composableBuilder(
    column: $table.correctCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hasUsedSilenceForgiveness => $composableBuilder(
    column: $table.hasUsedSilenceForgiveness,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get freezeExpiresAtMs => $composableBuilder(
    column: $table.freezeExpiresAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get accuracyRatio => $composableBuilder(
    column: $table.accuracyRatio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get xpEarned => $composableBuilder(
    column: $table.xpEarned,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get heartsLost => $composableBuilder(
    column: $table.heartsLost,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get completedAtMs => $composableBuilder(
    column: $table.completedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  $LocalUserProfileFilterComposer get userId {
    final $LocalUserProfileFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localUserProfile,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalUserProfileFilterComposer(
            $db: $db,
            $table: $db.localUserProfile,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> localLessonSessionItemsRefs(
    Expression<bool> Function($LocalLessonSessionItemsFilterComposer f) f,
  ) {
    final $LocalLessonSessionItemsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localLessonSessionItems,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalLessonSessionItemsFilterComposer(
            $db: $db,
            $table: $db.localLessonSessionItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $LocalLessonSessionsOrderingComposer
    extends Composer<_$AppDatabase, LocalLessonSessions> {
  $LocalLessonSessionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentIndex => $composableBuilder(
    column: $table.currentIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remainingHearts => $composableBuilder(
    column: $table.remainingHearts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get comboStreak => $composableBuilder(
    column: $table.comboStreak,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get correctCount => $composableBuilder(
    column: $table.correctCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hasUsedSilenceForgiveness => $composableBuilder(
    column: $table.hasUsedSilenceForgiveness,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get freezeExpiresAtMs => $composableBuilder(
    column: $table.freezeExpiresAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get accuracyRatio => $composableBuilder(
    column: $table.accuracyRatio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get xpEarned => $composableBuilder(
    column: $table.xpEarned,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get heartsLost => $composableBuilder(
    column: $table.heartsLost,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get completedAtMs => $composableBuilder(
    column: $table.completedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalUserProfileOrderingComposer get userId {
    final $LocalUserProfileOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localUserProfile,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalUserProfileOrderingComposer(
            $db: $db,
            $table: $db.localUserProfile,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalLessonSessionsAnnotationComposer
    extends Composer<_$AppDatabase, LocalLessonSessions> {
  $LocalLessonSessionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get currentIndex => $composableBuilder(
    column: $table.currentIndex,
    builder: (column) => column,
  );

  GeneratedColumn<int> get remainingHearts => $composableBuilder(
    column: $table.remainingHearts,
    builder: (column) => column,
  );

  GeneratedColumn<int> get comboStreak => $composableBuilder(
    column: $table.comboStreak,
    builder: (column) => column,
  );

  GeneratedColumn<int> get correctCount => $composableBuilder(
    column: $table.correctCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get hasUsedSilenceForgiveness => $composableBuilder(
    column: $table.hasUsedSilenceForgiveness,
    builder: (column) => column,
  );

  GeneratedColumn<int> get freezeExpiresAtMs => $composableBuilder(
    column: $table.freezeExpiresAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<double> get accuracyRatio => $composableBuilder(
    column: $table.accuracyRatio,
    builder: (column) => column,
  );

  GeneratedColumn<int> get xpEarned =>
      $composableBuilder(column: $table.xpEarned, builder: (column) => column);

  GeneratedColumn<int> get heartsLost => $composableBuilder(
    column: $table.heartsLost,
    builder: (column) => column,
  );

  GeneratedColumn<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get completedAtMs => $composableBuilder(
    column: $table.completedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  $LocalUserProfileAnnotationComposer get userId {
    final $LocalUserProfileAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localUserProfile,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalUserProfileAnnotationComposer(
            $db: $db,
            $table: $db.localUserProfile,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> localLessonSessionItemsRefs<T extends Object>(
    Expression<T> Function($LocalLessonSessionItemsAnnotationComposer a) f,
  ) {
    final $LocalLessonSessionItemsAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.localLessonSessionItems,
          getReferencedColumn: (t) => t.lessonId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $LocalLessonSessionItemsAnnotationComposer(
                $db: $db,
                $table: $db.localLessonSessionItems,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $LocalLessonSessionsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          LocalLessonSessions,
          LocalLessonSession,
          $LocalLessonSessionsFilterComposer,
          $LocalLessonSessionsOrderingComposer,
          $LocalLessonSessionsAnnotationComposer,
          $LocalLessonSessionsCreateCompanionBuilder,
          $LocalLessonSessionsUpdateCompanionBuilder,
          (LocalLessonSession, $LocalLessonSessionsReferences),
          LocalLessonSession,
          PrefetchHooks Function({
            bool userId,
            bool localLessonSessionItemsRefs,
          })
        > {
  $LocalLessonSessionsTableManager(_$AppDatabase db, LocalLessonSessions table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalLessonSessionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalLessonSessionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalLessonSessionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> currentIndex = const Value.absent(),
                Value<int> remainingHearts = const Value.absent(),
                Value<int> comboStreak = const Value.absent(),
                Value<int> correctCount = const Value.absent(),
                Value<int> hasUsedSilenceForgiveness = const Value.absent(),
                Value<int?> freezeExpiresAtMs = const Value.absent(),
                Value<double> accuracyRatio = const Value.absent(),
                Value<int> xpEarned = const Value.absent(),
                Value<int> heartsLost = const Value.absent(),
                Value<int> startedAtMs = const Value.absent(),
                Value<int?> completedAtMs = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalLessonSessionsCompanion(
                id: id,
                userId: userId,
                state: state,
                currentIndex: currentIndex,
                remainingHearts: remainingHearts,
                comboStreak: comboStreak,
                correctCount: correctCount,
                hasUsedSilenceForgiveness: hasUsedSilenceForgiveness,
                freezeExpiresAtMs: freezeExpiresAtMs,
                accuracyRatio: accuracyRatio,
                xpEarned: xpEarned,
                heartsLost: heartsLost,
                startedAtMs: startedAtMs,
                completedAtMs: completedAtMs,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                required String userId,
                required String state,
                Value<int> currentIndex = const Value.absent(),
                Value<int> remainingHearts = const Value.absent(),
                Value<int> comboStreak = const Value.absent(),
                Value<int> correctCount = const Value.absent(),
                Value<int> hasUsedSilenceForgiveness = const Value.absent(),
                Value<int?> freezeExpiresAtMs = const Value.absent(),
                Value<double> accuracyRatio = const Value.absent(),
                Value<int> xpEarned = const Value.absent(),
                Value<int> heartsLost = const Value.absent(),
                required int startedAtMs,
                Value<int?> completedAtMs = const Value.absent(),
                Value<String> syncStatus = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalLessonSessionsCompanion.insert(
                id: id,
                userId: userId,
                state: state,
                currentIndex: currentIndex,
                remainingHearts: remainingHearts,
                comboStreak: comboStreak,
                correctCount: correctCount,
                hasUsedSilenceForgiveness: hasUsedSilenceForgiveness,
                freezeExpiresAtMs: freezeExpiresAtMs,
                accuracyRatio: accuracyRatio,
                xpEarned: xpEarned,
                heartsLost: heartsLost,
                startedAtMs: startedAtMs,
                completedAtMs: completedAtMs,
                syncStatus: syncStatus,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalLessonSessions, LocalLessonSession>(table),
                  $LocalLessonSessionsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({userId = false, localLessonSessionItemsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (localLessonSessionItemsRefs) db.localLessonSessionItems,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (userId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.userId,
                            referencedTable: $LocalLessonSessionsReferences
                                ._userIdTable(db),
                            referencedColumn: $LocalLessonSessionsReferences
                                ._userIdTable(db)
                                .userId,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (localLessonSessionItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          LocalLessonSession,
                          LocalLessonSessions,
                          LocalLessonSessionItem,
                          LocalLessonSessionItems
                        >(
                          currentTable: table,
                          referencedTable: $LocalLessonSessionsReferences
                              ._localLessonSessionItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $LocalLessonSessionsReferences(
                                db,
                                table,
                                p0,
                              ).localLessonSessionItemsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'lesson_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $LocalLessonSessionsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      LocalLessonSessions,
      LocalLessonSession,
      $LocalLessonSessionsFilterComposer,
      $LocalLessonSessionsOrderingComposer,
      $LocalLessonSessionsAnnotationComposer,
      $LocalLessonSessionsCreateCompanionBuilder,
      $LocalLessonSessionsUpdateCompanionBuilder,
      (LocalLessonSession, $LocalLessonSessionsReferences),
      LocalLessonSession,
      PrefetchHooks Function({bool userId, bool localLessonSessionItemsRefs})
    >;
typedef $LocalLessonSessionItemsCreateCompanionBuilder =
    LocalLessonSessionItemsCompanion Function({
      required String lessonId,
      required int slotIndex,
      required String exerciseId,
      required String exerciseType,
      required String topic,
      required String question,
      Value<String> correctAnswer,
      Value<String> acceptableAnswersJson,
      Value<String> distractorsJson,
      Value<String> optionsJson,
      Value<String?> matchingPairsJson,
      Value<String?> audioText,
      Value<String?> explanation,
      Value<String> selectionMode,
      required int difficultyElo,
      required String cefrLevel,
      Value<int> rowid,
    });
typedef $LocalLessonSessionItemsUpdateCompanionBuilder =
    LocalLessonSessionItemsCompanion Function({
      Value<String> lessonId,
      Value<int> slotIndex,
      Value<String> exerciseId,
      Value<String> exerciseType,
      Value<String> topic,
      Value<String> question,
      Value<String> correctAnswer,
      Value<String> acceptableAnswersJson,
      Value<String> distractorsJson,
      Value<String> optionsJson,
      Value<String?> matchingPairsJson,
      Value<String?> audioText,
      Value<String?> explanation,
      Value<String> selectionMode,
      Value<int> difficultyElo,
      Value<String> cefrLevel,
      Value<int> rowid,
    });

final class $LocalLessonSessionItemsReferences
    extends
        BaseReferences<
          _$AppDatabase,
          LocalLessonSessionItems,
          LocalLessonSessionItem
        > {
  $LocalLessonSessionItemsReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static LocalLessonSessions _lessonIdTable(_$AppDatabase db) =>
      db.localLessonSessions.createAlias(
        'local_lesson_session_items__lesson_id__local_lesson_sessions__id',
      );

  $LocalLessonSessionsProcessedTableManager get lessonId {
    final $_column = $_itemColumn<String>('lesson_id')!;

    final manager = $LocalLessonSessionsTableManager(
      $_db,
      $_db.localLessonSessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lessonIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static CachedExercises _exerciseIdTable(_$AppDatabase db) =>
      db.cachedExercises.createAlias(
        'local_lesson_session_items__exercise_id__cached_exercises__id',
      );

  $CachedExercisesProcessedTableManager get exerciseId {
    final $_column = $_itemColumn<String>('exercise_id')!;

    final manager = $CachedExercisesTableManager(
      $_db,
      $_db.cachedExercises,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_exerciseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $LocalLessonSessionItemsFilterComposer
    extends Composer<_$AppDatabase, LocalLessonSessionItems> {
  $LocalLessonSessionItemsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get slotIndex => $composableBuilder(
    column: $table.slotIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exerciseType => $composableBuilder(
    column: $table.exerciseType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get topic => $composableBuilder(
    column: $table.topic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get correctAnswer => $composableBuilder(
    column: $table.correctAnswer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get acceptableAnswersJson => $composableBuilder(
    column: $table.acceptableAnswersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get distractorsJson => $composableBuilder(
    column: $table.distractorsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get matchingPairsJson => $composableBuilder(
    column: $table.matchingPairsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get audioText => $composableBuilder(
    column: $table.audioText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get selectionMode => $composableBuilder(
    column: $table.selectionMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get difficultyElo => $composableBuilder(
    column: $table.difficultyElo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cefrLevel => $composableBuilder(
    column: $table.cefrLevel,
    builder: (column) => ColumnFilters(column),
  );

  $LocalLessonSessionsFilterComposer get lessonId {
    final $LocalLessonSessionsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.localLessonSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalLessonSessionsFilterComposer(
            $db: $db,
            $table: $db.localLessonSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $CachedExercisesFilterComposer get exerciseId {
    final $CachedExercisesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exerciseId,
      referencedTable: $db.cachedExercises,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedExercisesFilterComposer(
            $db: $db,
            $table: $db.cachedExercises,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalLessonSessionItemsOrderingComposer
    extends Composer<_$AppDatabase, LocalLessonSessionItems> {
  $LocalLessonSessionItemsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get slotIndex => $composableBuilder(
    column: $table.slotIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exerciseType => $composableBuilder(
    column: $table.exerciseType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get topic => $composableBuilder(
    column: $table.topic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get correctAnswer => $composableBuilder(
    column: $table.correctAnswer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get acceptableAnswersJson => $composableBuilder(
    column: $table.acceptableAnswersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get distractorsJson => $composableBuilder(
    column: $table.distractorsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get matchingPairsJson => $composableBuilder(
    column: $table.matchingPairsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get audioText => $composableBuilder(
    column: $table.audioText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get selectionMode => $composableBuilder(
    column: $table.selectionMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get difficultyElo => $composableBuilder(
    column: $table.difficultyElo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cefrLevel => $composableBuilder(
    column: $table.cefrLevel,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalLessonSessionsOrderingComposer get lessonId {
    final $LocalLessonSessionsOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.localLessonSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalLessonSessionsOrderingComposer(
            $db: $db,
            $table: $db.localLessonSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $CachedExercisesOrderingComposer get exerciseId {
    final $CachedExercisesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exerciseId,
      referencedTable: $db.cachedExercises,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedExercisesOrderingComposer(
            $db: $db,
            $table: $db.cachedExercises,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalLessonSessionItemsAnnotationComposer
    extends Composer<_$AppDatabase, LocalLessonSessionItems> {
  $LocalLessonSessionItemsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get slotIndex =>
      $composableBuilder(column: $table.slotIndex, builder: (column) => column);

  GeneratedColumn<String> get exerciseType => $composableBuilder(
    column: $table.exerciseType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get topic =>
      $composableBuilder(column: $table.topic, builder: (column) => column);

  GeneratedColumn<String> get question =>
      $composableBuilder(column: $table.question, builder: (column) => column);

  GeneratedColumn<String> get correctAnswer => $composableBuilder(
    column: $table.correctAnswer,
    builder: (column) => column,
  );

  GeneratedColumn<String> get acceptableAnswersJson => $composableBuilder(
    column: $table.acceptableAnswersJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get distractorsJson => $composableBuilder(
    column: $table.distractorsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get matchingPairsJson => $composableBuilder(
    column: $table.matchingPairsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get audioText =>
      $composableBuilder(column: $table.audioText, builder: (column) => column);

  GeneratedColumn<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get selectionMode => $composableBuilder(
    column: $table.selectionMode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get difficultyElo => $composableBuilder(
    column: $table.difficultyElo,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cefrLevel =>
      $composableBuilder(column: $table.cefrLevel, builder: (column) => column);

  $LocalLessonSessionsAnnotationComposer get lessonId {
    final $LocalLessonSessionsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.localLessonSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalLessonSessionsAnnotationComposer(
            $db: $db,
            $table: $db.localLessonSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $CachedExercisesAnnotationComposer get exerciseId {
    final $CachedExercisesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.exerciseId,
      referencedTable: $db.cachedExercises,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedExercisesAnnotationComposer(
            $db: $db,
            $table: $db.cachedExercises,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalLessonSessionItemsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          LocalLessonSessionItems,
          LocalLessonSessionItem,
          $LocalLessonSessionItemsFilterComposer,
          $LocalLessonSessionItemsOrderingComposer,
          $LocalLessonSessionItemsAnnotationComposer,
          $LocalLessonSessionItemsCreateCompanionBuilder,
          $LocalLessonSessionItemsUpdateCompanionBuilder,
          (LocalLessonSessionItem, $LocalLessonSessionItemsReferences),
          LocalLessonSessionItem,
          PrefetchHooks Function({bool lessonId, bool exerciseId})
        > {
  $LocalLessonSessionItemsTableManager(
    _$AppDatabase db,
    LocalLessonSessionItems table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalLessonSessionItemsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalLessonSessionItemsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalLessonSessionItemsAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> lessonId = const Value.absent(),
                Value<int> slotIndex = const Value.absent(),
                Value<String> exerciseId = const Value.absent(),
                Value<String> exerciseType = const Value.absent(),
                Value<String> topic = const Value.absent(),
                Value<String> question = const Value.absent(),
                Value<String> correctAnswer = const Value.absent(),
                Value<String> acceptableAnswersJson = const Value.absent(),
                Value<String> distractorsJson = const Value.absent(),
                Value<String> optionsJson = const Value.absent(),
                Value<String?> matchingPairsJson = const Value.absent(),
                Value<String?> audioText = const Value.absent(),
                Value<String?> explanation = const Value.absent(),
                Value<String> selectionMode = const Value.absent(),
                Value<int> difficultyElo = const Value.absent(),
                Value<String> cefrLevel = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalLessonSessionItemsCompanion(
                lessonId: lessonId,
                slotIndex: slotIndex,
                exerciseId: exerciseId,
                exerciseType: exerciseType,
                topic: topic,
                question: question,
                correctAnswer: correctAnswer,
                acceptableAnswersJson: acceptableAnswersJson,
                distractorsJson: distractorsJson,
                optionsJson: optionsJson,
                matchingPairsJson: matchingPairsJson,
                audioText: audioText,
                explanation: explanation,
                selectionMode: selectionMode,
                difficultyElo: difficultyElo,
                cefrLevel: cefrLevel,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String lessonId,
                required int slotIndex,
                required String exerciseId,
                required String exerciseType,
                required String topic,
                required String question,
                Value<String> correctAnswer = const Value.absent(),
                Value<String> acceptableAnswersJson = const Value.absent(),
                Value<String> distractorsJson = const Value.absent(),
                Value<String> optionsJson = const Value.absent(),
                Value<String?> matchingPairsJson = const Value.absent(),
                Value<String?> audioText = const Value.absent(),
                Value<String?> explanation = const Value.absent(),
                Value<String> selectionMode = const Value.absent(),
                required int difficultyElo,
                required String cefrLevel,
                Value<int> rowid = const Value.absent(),
              }) => LocalLessonSessionItemsCompanion.insert(
                lessonId: lessonId,
                slotIndex: slotIndex,
                exerciseId: exerciseId,
                exerciseType: exerciseType,
                topic: topic,
                question: question,
                correctAnswer: correctAnswer,
                acceptableAnswersJson: acceptableAnswersJson,
                distractorsJson: distractorsJson,
                optionsJson: optionsJson,
                matchingPairsJson: matchingPairsJson,
                audioText: audioText,
                explanation: explanation,
                selectionMode: selectionMode,
                difficultyElo: difficultyElo,
                cefrLevel: cefrLevel,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalLessonSessionItems, LocalLessonSessionItem>(
                    table,
                  ),
                  $LocalLessonSessionItemsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({lessonId = false, exerciseId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (lessonId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.lessonId,
                        referencedTable: $LocalLessonSessionItemsReferences
                            ._lessonIdTable(db),
                        referencedColumn: $LocalLessonSessionItemsReferences
                            ._lessonIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (exerciseId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.exerciseId,
                        referencedTable: $LocalLessonSessionItemsReferences
                            ._exerciseIdTable(db),
                        referencedColumn: $LocalLessonSessionItemsReferences
                            ._exerciseIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $LocalLessonSessionItemsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      LocalLessonSessionItems,
      LocalLessonSessionItem,
      $LocalLessonSessionItemsFilterComposer,
      $LocalLessonSessionItemsOrderingComposer,
      $LocalLessonSessionItemsAnnotationComposer,
      $LocalLessonSessionItemsCreateCompanionBuilder,
      $LocalLessonSessionItemsUpdateCompanionBuilder,
      (LocalLessonSessionItem, $LocalLessonSessionItemsReferences),
      LocalLessonSessionItem,
      PrefetchHooks Function({bool lessonId, bool exerciseId})
    >;
typedef $CachedQuestsCreateCompanionBuilder = CachedQuestsCompanion Function({
  Value<String?> id,
  required String userId,
  required String actionType,
  required int targetAmount,
  Value<int> currentAmount,
  required int rewardGems,
  Value<int> isCompleted,
  Value<int> rewardClaimed,
  required int expiresAtMs,
  required int updatedAtMs,
  Value<int> rowid,
});
typedef $CachedQuestsUpdateCompanionBuilder = CachedQuestsCompanion Function({
  Value<String?> id,
  Value<String> userId,
  Value<String> actionType,
  Value<int> targetAmount,
  Value<int> currentAmount,
  Value<int> rewardGems,
  Value<int> isCompleted,
  Value<int> rewardClaimed,
  Value<int> expiresAtMs,
  Value<int> updatedAtMs,
  Value<int> rowid,
});

final class $CachedQuestsReferences
    extends BaseReferences<_$AppDatabase, CachedQuests, CachedQuest> {
  $CachedQuestsReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalUserProfile _userIdTable(_$AppDatabase db) => db.localUserProfile
      .createAlias('cached_quests__user_id__local_user_profile__user_id');

  $LocalUserProfileProcessedTableManager get userId {
    final $_column = $_itemColumn<String>('user_id')!;

    final manager = $LocalUserProfileTableManager(
      $_db,
      $_db.localUserProfile,
    ).filter((f) => f.userId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $CachedQuestsFilterComposer
    extends Composer<_$AppDatabase, CachedQuests> {
  $CachedQuestsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actionType => $composableBuilder(
    column: $table.actionType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetAmount => $composableBuilder(
    column: $table.targetAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentAmount => $composableBuilder(
    column: $table.currentAmount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rewardGems => $composableBuilder(
    column: $table.rewardGems,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isCompleted => $composableBuilder(
    column: $table.isCompleted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rewardClaimed => $composableBuilder(
    column: $table.rewardClaimed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expiresAtMs => $composableBuilder(
    column: $table.expiresAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  $LocalUserProfileFilterComposer get userId {
    final $LocalUserProfileFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localUserProfile,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalUserProfileFilterComposer(
            $db: $db,
            $table: $db.localUserProfile,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $CachedQuestsOrderingComposer
    extends Composer<_$AppDatabase, CachedQuests> {
  $CachedQuestsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actionType => $composableBuilder(
    column: $table.actionType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetAmount => $composableBuilder(
    column: $table.targetAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentAmount => $composableBuilder(
    column: $table.currentAmount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rewardGems => $composableBuilder(
    column: $table.rewardGems,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isCompleted => $composableBuilder(
    column: $table.isCompleted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rewardClaimed => $composableBuilder(
    column: $table.rewardClaimed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expiresAtMs => $composableBuilder(
    column: $table.expiresAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalUserProfileOrderingComposer get userId {
    final $LocalUserProfileOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localUserProfile,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalUserProfileOrderingComposer(
            $db: $db,
            $table: $db.localUserProfile,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $CachedQuestsAnnotationComposer
    extends Composer<_$AppDatabase, CachedQuests> {
  $CachedQuestsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get actionType => $composableBuilder(
    column: $table.actionType,
    builder: (column) => column,
  );

  GeneratedColumn<int> get targetAmount => $composableBuilder(
    column: $table.targetAmount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get currentAmount => $composableBuilder(
    column: $table.currentAmount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get rewardGems => $composableBuilder(
    column: $table.rewardGems,
    builder: (column) => column,
  );

  GeneratedColumn<int> get isCompleted => $composableBuilder(
    column: $table.isCompleted,
    builder: (column) => column,
  );

  GeneratedColumn<int> get rewardClaimed => $composableBuilder(
    column: $table.rewardClaimed,
    builder: (column) => column,
  );

  GeneratedColumn<int> get expiresAtMs => $composableBuilder(
    column: $table.expiresAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  $LocalUserProfileAnnotationComposer get userId {
    final $LocalUserProfileAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localUserProfile,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalUserProfileAnnotationComposer(
            $db: $db,
            $table: $db.localUserProfile,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $CachedQuestsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          CachedQuests,
          CachedQuest,
          $CachedQuestsFilterComposer,
          $CachedQuestsOrderingComposer,
          $CachedQuestsAnnotationComposer,
          $CachedQuestsCreateCompanionBuilder,
          $CachedQuestsUpdateCompanionBuilder,
          (CachedQuest, $CachedQuestsReferences),
          CachedQuest,
          PrefetchHooks Function({bool userId})
        > {
  $CachedQuestsTableManager(_$AppDatabase db, CachedQuests table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CachedQuestsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $CachedQuestsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $CachedQuestsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> actionType = const Value.absent(),
                Value<int> targetAmount = const Value.absent(),
                Value<int> currentAmount = const Value.absent(),
                Value<int> rewardGems = const Value.absent(),
                Value<int> isCompleted = const Value.absent(),
                Value<int> rewardClaimed = const Value.absent(),
                Value<int> expiresAtMs = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedQuestsCompanion(
                id: id,
                userId: userId,
                actionType: actionType,
                targetAmount: targetAmount,
                currentAmount: currentAmount,
                rewardGems: rewardGems,
                isCompleted: isCompleted,
                rewardClaimed: rewardClaimed,
                expiresAtMs: expiresAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                required String userId,
                required String actionType,
                required int targetAmount,
                Value<int> currentAmount = const Value.absent(),
                required int rewardGems,
                Value<int> isCompleted = const Value.absent(),
                Value<int> rewardClaimed = const Value.absent(),
                required int expiresAtMs,
                required int updatedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => CachedQuestsCompanion.insert(
                id: id,
                userId: userId,
                actionType: actionType,
                targetAmount: targetAmount,
                currentAmount: currentAmount,
                rewardGems: rewardGems,
                isCompleted: isCompleted,
                rewardClaimed: rewardClaimed,
                expiresAtMs: expiresAtMs,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<CachedQuests, CachedQuest>(table),
                  $CachedQuestsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({userId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (userId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.userId,
                        referencedTable: $CachedQuestsReferences._userIdTable(
                          db,
                        ),
                        referencedColumn: $CachedQuestsReferences
                            ._userIdTable(db)
                            .userId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $CachedQuestsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      CachedQuests,
      CachedQuest,
      $CachedQuestsFilterComposer,
      $CachedQuestsOrderingComposer,
      $CachedQuestsAnnotationComposer,
      $CachedQuestsCreateCompanionBuilder,
      $CachedQuestsUpdateCompanionBuilder,
      (CachedQuest, $CachedQuestsReferences),
      CachedQuest,
      PrefetchHooks Function({bool userId})
    >;
typedef $CachedLeagueSnapshotCreateCompanionBuilder =
    CachedLeagueSnapshotCompanion Function({
      required String leagueId,
      required String userId,
      required String displayName,
      required String tier,
      Value<int> weeklyXp,
      required int rank,
      required String zone,
      required int promotionXpThreshold,
      required int relegationXpThreshold,
      required int cycleEndsAtMs,
      Value<int?> lastActivityAtMs,
      required int fetchedAtMs,
      Value<int> rowid,
    });
typedef $CachedLeagueSnapshotUpdateCompanionBuilder =
    CachedLeagueSnapshotCompanion Function({
      Value<String> leagueId,
      Value<String> userId,
      Value<String> displayName,
      Value<String> tier,
      Value<int> weeklyXp,
      Value<int> rank,
      Value<String> zone,
      Value<int> promotionXpThreshold,
      Value<int> relegationXpThreshold,
      Value<int> cycleEndsAtMs,
      Value<int?> lastActivityAtMs,
      Value<int> fetchedAtMs,
      Value<int> rowid,
    });

class $CachedLeagueSnapshotFilterComposer
    extends Composer<_$AppDatabase, CachedLeagueSnapshot> {
  $CachedLeagueSnapshotFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get leagueId => $composableBuilder(
    column: $table.leagueId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tier => $composableBuilder(
    column: $table.tier,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get weeklyXp => $composableBuilder(
    column: $table.weeklyXp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rank => $composableBuilder(
    column: $table.rank,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get zone => $composableBuilder(
    column: $table.zone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get promotionXpThreshold => $composableBuilder(
    column: $table.promotionXpThreshold,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get relegationXpThreshold => $composableBuilder(
    column: $table.relegationXpThreshold,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cycleEndsAtMs => $composableBuilder(
    column: $table.cycleEndsAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastActivityAtMs => $composableBuilder(
    column: $table.lastActivityAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fetchedAtMs => $composableBuilder(
    column: $table.fetchedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $CachedLeagueSnapshotOrderingComposer
    extends Composer<_$AppDatabase, CachedLeagueSnapshot> {
  $CachedLeagueSnapshotOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get leagueId => $composableBuilder(
    column: $table.leagueId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tier => $composableBuilder(
    column: $table.tier,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get weeklyXp => $composableBuilder(
    column: $table.weeklyXp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rank => $composableBuilder(
    column: $table.rank,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get zone => $composableBuilder(
    column: $table.zone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get promotionXpThreshold => $composableBuilder(
    column: $table.promotionXpThreshold,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get relegationXpThreshold => $composableBuilder(
    column: $table.relegationXpThreshold,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cycleEndsAtMs => $composableBuilder(
    column: $table.cycleEndsAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastActivityAtMs => $composableBuilder(
    column: $table.lastActivityAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fetchedAtMs => $composableBuilder(
    column: $table.fetchedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $CachedLeagueSnapshotAnnotationComposer
    extends Composer<_$AppDatabase, CachedLeagueSnapshot> {
  $CachedLeagueSnapshotAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get leagueId =>
      $composableBuilder(column: $table.leagueId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tier =>
      $composableBuilder(column: $table.tier, builder: (column) => column);

  GeneratedColumn<int> get weeklyXp =>
      $composableBuilder(column: $table.weeklyXp, builder: (column) => column);

  GeneratedColumn<int> get rank =>
      $composableBuilder(column: $table.rank, builder: (column) => column);

  GeneratedColumn<String> get zone =>
      $composableBuilder(column: $table.zone, builder: (column) => column);

  GeneratedColumn<int> get promotionXpThreshold => $composableBuilder(
    column: $table.promotionXpThreshold,
    builder: (column) => column,
  );

  GeneratedColumn<int> get relegationXpThreshold => $composableBuilder(
    column: $table.relegationXpThreshold,
    builder: (column) => column,
  );

  GeneratedColumn<int> get cycleEndsAtMs => $composableBuilder(
    column: $table.cycleEndsAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastActivityAtMs => $composableBuilder(
    column: $table.lastActivityAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fetchedAtMs => $composableBuilder(
    column: $table.fetchedAtMs,
    builder: (column) => column,
  );
}

class $CachedLeagueSnapshotTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          CachedLeagueSnapshot,
          CachedLeagueSnapshotData,
          $CachedLeagueSnapshotFilterComposer,
          $CachedLeagueSnapshotOrderingComposer,
          $CachedLeagueSnapshotAnnotationComposer,
          $CachedLeagueSnapshotCreateCompanionBuilder,
          $CachedLeagueSnapshotUpdateCompanionBuilder,
          (
            CachedLeagueSnapshotData,
            BaseReferences<
              _$AppDatabase,
              CachedLeagueSnapshot,
              CachedLeagueSnapshotData
            >,
          ),
          CachedLeagueSnapshotData,
          PrefetchHooks Function()
        > {
  $CachedLeagueSnapshotTableManager(
    _$AppDatabase db,
    CachedLeagueSnapshot table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CachedLeagueSnapshotFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $CachedLeagueSnapshotOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $CachedLeagueSnapshotAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> leagueId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> tier = const Value.absent(),
                Value<int> weeklyXp = const Value.absent(),
                Value<int> rank = const Value.absent(),
                Value<String> zone = const Value.absent(),
                Value<int> promotionXpThreshold = const Value.absent(),
                Value<int> relegationXpThreshold = const Value.absent(),
                Value<int> cycleEndsAtMs = const Value.absent(),
                Value<int?> lastActivityAtMs = const Value.absent(),
                Value<int> fetchedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedLeagueSnapshotCompanion(
                leagueId: leagueId,
                userId: userId,
                displayName: displayName,
                tier: tier,
                weeklyXp: weeklyXp,
                rank: rank,
                zone: zone,
                promotionXpThreshold: promotionXpThreshold,
                relegationXpThreshold: relegationXpThreshold,
                cycleEndsAtMs: cycleEndsAtMs,
                lastActivityAtMs: lastActivityAtMs,
                fetchedAtMs: fetchedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String leagueId,
                required String userId,
                required String displayName,
                required String tier,
                Value<int> weeklyXp = const Value.absent(),
                required int rank,
                required String zone,
                required int promotionXpThreshold,
                required int relegationXpThreshold,
                required int cycleEndsAtMs,
                Value<int?> lastActivityAtMs = const Value.absent(),
                required int fetchedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => CachedLeagueSnapshotCompanion.insert(
                leagueId: leagueId,
                userId: userId,
                displayName: displayName,
                tier: tier,
                weeklyXp: weeklyXp,
                rank: rank,
                zone: zone,
                promotionXpThreshold: promotionXpThreshold,
                relegationXpThreshold: relegationXpThreshold,
                cycleEndsAtMs: cycleEndsAtMs,
                lastActivityAtMs: lastActivityAtMs,
                fetchedAtMs: fetchedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<CachedLeagueSnapshot, CachedLeagueSnapshotData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    CachedLeagueSnapshot,
                    CachedLeagueSnapshotData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $CachedLeagueSnapshotProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      CachedLeagueSnapshot,
      CachedLeagueSnapshotData,
      $CachedLeagueSnapshotFilterComposer,
      $CachedLeagueSnapshotOrderingComposer,
      $CachedLeagueSnapshotAnnotationComposer,
      $CachedLeagueSnapshotCreateCompanionBuilder,
      $CachedLeagueSnapshotUpdateCompanionBuilder,
      (
        CachedLeagueSnapshotData,
        BaseReferences<
          _$AppDatabase,
          CachedLeagueSnapshot,
          CachedLeagueSnapshotData
        >,
      ),
      CachedLeagueSnapshotData,
      PrefetchHooks Function()
    >;
typedef $LocalCrdtCountersCreateCompanionBuilder =
    LocalCrdtCountersCompanion Function({
      Value<String?> deviceId,
      required String userId,
      Value<int> xpDeltaPending,
      Value<int> gemsDeltaPending,
      required int updatedAtMs,
      Value<int> rowid,
    });
typedef $LocalCrdtCountersUpdateCompanionBuilder =
    LocalCrdtCountersCompanion Function({
      Value<String?> deviceId,
      Value<String> userId,
      Value<int> xpDeltaPending,
      Value<int> gemsDeltaPending,
      Value<int> updatedAtMs,
      Value<int> rowid,
    });

final class $LocalCrdtCountersReferences
    extends BaseReferences<_$AppDatabase, LocalCrdtCounters, LocalCrdtCounter> {
  $LocalCrdtCountersReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalUserProfile _userIdTable(_$AppDatabase db) => db.localUserProfile
      .createAlias('local_crdt_counters__user_id__local_user_profile__user_id');

  $LocalUserProfileProcessedTableManager get userId {
    final $_column = $_itemColumn<String>('user_id')!;

    final manager = $LocalUserProfileTableManager(
      $_db,
      $_db.localUserProfile,
    ).filter((f) => f.userId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $LocalCrdtCountersFilterComposer
    extends Composer<_$AppDatabase, LocalCrdtCounters> {
  $LocalCrdtCountersFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get xpDeltaPending => $composableBuilder(
    column: $table.xpDeltaPending,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get gemsDeltaPending => $composableBuilder(
    column: $table.gemsDeltaPending,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  $LocalUserProfileFilterComposer get userId {
    final $LocalUserProfileFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localUserProfile,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalUserProfileFilterComposer(
            $db: $db,
            $table: $db.localUserProfile,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalCrdtCountersOrderingComposer
    extends Composer<_$AppDatabase, LocalCrdtCounters> {
  $LocalCrdtCountersOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get xpDeltaPending => $composableBuilder(
    column: $table.xpDeltaPending,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get gemsDeltaPending => $composableBuilder(
    column: $table.gemsDeltaPending,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalUserProfileOrderingComposer get userId {
    final $LocalUserProfileOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localUserProfile,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalUserProfileOrderingComposer(
            $db: $db,
            $table: $db.localUserProfile,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalCrdtCountersAnnotationComposer
    extends Composer<_$AppDatabase, LocalCrdtCounters> {
  $LocalCrdtCountersAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get xpDeltaPending => $composableBuilder(
    column: $table.xpDeltaPending,
    builder: (column) => column,
  );

  GeneratedColumn<int> get gemsDeltaPending => $composableBuilder(
    column: $table.gemsDeltaPending,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  $LocalUserProfileAnnotationComposer get userId {
    final $LocalUserProfileAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.localUserProfile,
      getReferencedColumn: (t) => t.userId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalUserProfileAnnotationComposer(
            $db: $db,
            $table: $db.localUserProfile,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalCrdtCountersTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          LocalCrdtCounters,
          LocalCrdtCounter,
          $LocalCrdtCountersFilterComposer,
          $LocalCrdtCountersOrderingComposer,
          $LocalCrdtCountersAnnotationComposer,
          $LocalCrdtCountersCreateCompanionBuilder,
          $LocalCrdtCountersUpdateCompanionBuilder,
          (LocalCrdtCounter, $LocalCrdtCountersReferences),
          LocalCrdtCounter,
          PrefetchHooks Function({bool userId})
        > {
  $LocalCrdtCountersTableManager(_$AppDatabase db, LocalCrdtCounters table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalCrdtCountersFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalCrdtCountersOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalCrdtCountersAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String?> deviceId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<int> xpDeltaPending = const Value.absent(),
                Value<int> gemsDeltaPending = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalCrdtCountersCompanion(
                deviceId: deviceId,
                userId: userId,
                xpDeltaPending: xpDeltaPending,
                gemsDeltaPending: gemsDeltaPending,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String?> deviceId = const Value.absent(),
                required String userId,
                Value<int> xpDeltaPending = const Value.absent(),
                Value<int> gemsDeltaPending = const Value.absent(),
                required int updatedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => LocalCrdtCountersCompanion.insert(
                deviceId: deviceId,
                userId: userId,
                xpDeltaPending: xpDeltaPending,
                gemsDeltaPending: gemsDeltaPending,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalCrdtCounters, LocalCrdtCounter>(table),
                  $LocalCrdtCountersReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({userId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (userId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.userId,
                        referencedTable: $LocalCrdtCountersReferences
                            ._userIdTable(db),
                        referencedColumn: $LocalCrdtCountersReferences
                            ._userIdTable(db)
                            .userId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $LocalCrdtCountersProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      LocalCrdtCounters,
      LocalCrdtCounter,
      $LocalCrdtCountersFilterComposer,
      $LocalCrdtCountersOrderingComposer,
      $LocalCrdtCountersAnnotationComposer,
      $LocalCrdtCountersCreateCompanionBuilder,
      $LocalCrdtCountersUpdateCompanionBuilder,
      (LocalCrdtCounter, $LocalCrdtCountersReferences),
      LocalCrdtCounter,
      PrefetchHooks Function({bool userId})
    >;
typedef $OfflineMutationOutboxCreateCompanionBuilder =
    OfflineMutationOutboxCompanion Function({
      Value<int> outboxId,
      required String idempotencyKey,
      required String operationType,
      required String httpMethod,
      required String endpointPath,
      required String payloadJson,
      required int createdAtMs,
      Value<int> retryCount,
      Value<int> maxRetries,
      required int nextRetryAtMs,
      Value<String> status,
      Value<String?> lastErrorCode,
    });
typedef $OfflineMutationOutboxUpdateCompanionBuilder =
    OfflineMutationOutboxCompanion Function({
      Value<int> outboxId,
      Value<String> idempotencyKey,
      Value<String> operationType,
      Value<String> httpMethod,
      Value<String> endpointPath,
      Value<String> payloadJson,
      Value<int> createdAtMs,
      Value<int> retryCount,
      Value<int> maxRetries,
      Value<int> nextRetryAtMs,
      Value<String> status,
      Value<String?> lastErrorCode,
    });

class $OfflineMutationOutboxFilterComposer
    extends Composer<_$AppDatabase, OfflineMutationOutbox> {
  $OfflineMutationOutboxFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get outboxId => $composableBuilder(
    column: $table.outboxId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operationType => $composableBuilder(
    column: $table.operationType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get httpMethod => $composableBuilder(
    column: $table.httpMethod,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endpointPath => $composableBuilder(
    column: $table.endpointPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxRetries => $composableBuilder(
    column: $table.maxRetries,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextRetryAtMs => $composableBuilder(
    column: $table.nextRetryAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnFilters(column),
  );
}

class $OfflineMutationOutboxOrderingComposer
    extends Composer<_$AppDatabase, OfflineMutationOutbox> {
  $OfflineMutationOutboxOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get outboxId => $composableBuilder(
    column: $table.outboxId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operationType => $composableBuilder(
    column: $table.operationType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get httpMethod => $composableBuilder(
    column: $table.httpMethod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endpointPath => $composableBuilder(
    column: $table.endpointPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxRetries => $composableBuilder(
    column: $table.maxRetries,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextRetryAtMs => $composableBuilder(
    column: $table.nextRetryAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnOrderings(column),
  );
}

class $OfflineMutationOutboxAnnotationComposer
    extends Composer<_$AppDatabase, OfflineMutationOutbox> {
  $OfflineMutationOutboxAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get outboxId =>
      $composableBuilder(column: $table.outboxId, builder: (column) => column);

  GeneratedColumn<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get operationType => $composableBuilder(
    column: $table.operationType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get httpMethod => $composableBuilder(
    column: $table.httpMethod,
    builder: (column) => column,
  );

  GeneratedColumn<String> get endpointPath => $composableBuilder(
    column: $table.endpointPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get maxRetries => $composableBuilder(
    column: $table.maxRetries,
    builder: (column) => column,
  );

  GeneratedColumn<int> get nextRetryAtMs => $composableBuilder(
    column: $table.nextRetryAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => column,
  );
}

class $OfflineMutationOutboxTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          OfflineMutationOutbox,
          OfflineMutationOutboxData,
          $OfflineMutationOutboxFilterComposer,
          $OfflineMutationOutboxOrderingComposer,
          $OfflineMutationOutboxAnnotationComposer,
          $OfflineMutationOutboxCreateCompanionBuilder,
          $OfflineMutationOutboxUpdateCompanionBuilder,
          (
            OfflineMutationOutboxData,
            BaseReferences<
              _$AppDatabase,
              OfflineMutationOutbox,
              OfflineMutationOutboxData
            >,
          ),
          OfflineMutationOutboxData,
          PrefetchHooks Function()
        > {
  $OfflineMutationOutboxTableManager(
    _$AppDatabase db,
    OfflineMutationOutbox table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $OfflineMutationOutboxFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $OfflineMutationOutboxOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $OfflineMutationOutboxAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> outboxId = const Value.absent(),
                Value<String> idempotencyKey = const Value.absent(),
                Value<String> operationType = const Value.absent(),
                Value<String> httpMethod = const Value.absent(),
                Value<String> endpointPath = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<int> maxRetries = const Value.absent(),
                Value<int> nextRetryAtMs = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> lastErrorCode = const Value.absent(),
              }) => OfflineMutationOutboxCompanion(
                outboxId: outboxId,
                idempotencyKey: idempotencyKey,
                operationType: operationType,
                httpMethod: httpMethod,
                endpointPath: endpointPath,
                payloadJson: payloadJson,
                createdAtMs: createdAtMs,
                retryCount: retryCount,
                maxRetries: maxRetries,
                nextRetryAtMs: nextRetryAtMs,
                status: status,
                lastErrorCode: lastErrorCode,
              ),
          createCompanionCallback:
              ({
                Value<int> outboxId = const Value.absent(),
                required String idempotencyKey,
                required String operationType,
                required String httpMethod,
                required String endpointPath,
                required String payloadJson,
                required int createdAtMs,
                Value<int> retryCount = const Value.absent(),
                Value<int> maxRetries = const Value.absent(),
                required int nextRetryAtMs,
                Value<String> status = const Value.absent(),
                Value<String?> lastErrorCode = const Value.absent(),
              }) => OfflineMutationOutboxCompanion.insert(
                outboxId: outboxId,
                idempotencyKey: idempotencyKey,
                operationType: operationType,
                httpMethod: httpMethod,
                endpointPath: endpointPath,
                payloadJson: payloadJson,
                createdAtMs: createdAtMs,
                retryCount: retryCount,
                maxRetries: maxRetries,
                nextRetryAtMs: nextRetryAtMs,
                status: status,
                lastErrorCode: lastErrorCode,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<OfflineMutationOutbox, OfflineMutationOutboxData>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    OfflineMutationOutbox,
                    OfflineMutationOutboxData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $OfflineMutationOutboxProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      OfflineMutationOutbox,
      OfflineMutationOutboxData,
      $OfflineMutationOutboxFilterComposer,
      $OfflineMutationOutboxOrderingComposer,
      $OfflineMutationOutboxAnnotationComposer,
      $OfflineMutationOutboxCreateCompanionBuilder,
      $OfflineMutationOutboxUpdateCompanionBuilder,
      (
        OfflineMutationOutboxData,
        BaseReferences<
          _$AppDatabase,
          OfflineMutationOutbox,
          OfflineMutationOutboxData
        >,
      ),
      OfflineMutationOutboxData,
      PrefetchHooks Function()
    >;
typedef $CachedPresetsCreateCompanionBuilder = CachedPresetsCompanion Function({
  Value<String?> id,
  required String titleRu,
  required String titleEn,
  required String sessionMode,
  required String minCefrLevel,
  Value<String> recommendedForLevelsJson,
  Value<String> interestCodesJson,
  required int targetDurationMinutes,
  Value<String> selectionConfigJson,
  required int updatedAtMs,
  Value<int> rowid,
});
typedef $CachedPresetsUpdateCompanionBuilder = CachedPresetsCompanion Function({
  Value<String?> id,
  Value<String> titleRu,
  Value<String> titleEn,
  Value<String> sessionMode,
  Value<String> minCefrLevel,
  Value<String> recommendedForLevelsJson,
  Value<String> interestCodesJson,
  Value<int> targetDurationMinutes,
  Value<String> selectionConfigJson,
  Value<int> updatedAtMs,
  Value<int> rowid,
});

class $CachedPresetsFilterComposer
    extends Composer<_$AppDatabase, CachedPresets> {
  $CachedPresetsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleRu => $composableBuilder(
    column: $table.titleRu,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get titleEn => $composableBuilder(
    column: $table.titleEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionMode => $composableBuilder(
    column: $table.sessionMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get minCefrLevel => $composableBuilder(
    column: $table.minCefrLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recommendedForLevelsJson => $composableBuilder(
    column: $table.recommendedForLevelsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get interestCodesJson => $composableBuilder(
    column: $table.interestCodesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get targetDurationMinutes => $composableBuilder(
    column: $table.targetDurationMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get selectionConfigJson => $composableBuilder(
    column: $table.selectionConfigJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $CachedPresetsOrderingComposer
    extends Composer<_$AppDatabase, CachedPresets> {
  $CachedPresetsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleRu => $composableBuilder(
    column: $table.titleRu,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get titleEn => $composableBuilder(
    column: $table.titleEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionMode => $composableBuilder(
    column: $table.sessionMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get minCefrLevel => $composableBuilder(
    column: $table.minCefrLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recommendedForLevelsJson => $composableBuilder(
    column: $table.recommendedForLevelsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get interestCodesJson => $composableBuilder(
    column: $table.interestCodesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get targetDurationMinutes => $composableBuilder(
    column: $table.targetDurationMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get selectionConfigJson => $composableBuilder(
    column: $table.selectionConfigJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $CachedPresetsAnnotationComposer
    extends Composer<_$AppDatabase, CachedPresets> {
  $CachedPresetsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get titleRu =>
      $composableBuilder(column: $table.titleRu, builder: (column) => column);

  GeneratedColumn<String> get titleEn =>
      $composableBuilder(column: $table.titleEn, builder: (column) => column);

  GeneratedColumn<String> get sessionMode => $composableBuilder(
    column: $table.sessionMode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get minCefrLevel => $composableBuilder(
    column: $table.minCefrLevel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recommendedForLevelsJson => $composableBuilder(
    column: $table.recommendedForLevelsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get interestCodesJson => $composableBuilder(
    column: $table.interestCodesJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get targetDurationMinutes => $composableBuilder(
    column: $table.targetDurationMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get selectionConfigJson => $composableBuilder(
    column: $table.selectionConfigJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );
}

class $CachedPresetsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          CachedPresets,
          CachedPreset,
          $CachedPresetsFilterComposer,
          $CachedPresetsOrderingComposer,
          $CachedPresetsAnnotationComposer,
          $CachedPresetsCreateCompanionBuilder,
          $CachedPresetsUpdateCompanionBuilder,
          (
            CachedPreset,
            BaseReferences<_$AppDatabase, CachedPresets, CachedPreset>,
          ),
          CachedPreset,
          PrefetchHooks Function()
        > {
  $CachedPresetsTableManager(_$AppDatabase db, CachedPresets table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CachedPresetsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $CachedPresetsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $CachedPresetsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                Value<String> titleRu = const Value.absent(),
                Value<String> titleEn = const Value.absent(),
                Value<String> sessionMode = const Value.absent(),
                Value<String> minCefrLevel = const Value.absent(),
                Value<String> recommendedForLevelsJson = const Value.absent(),
                Value<String> interestCodesJson = const Value.absent(),
                Value<int> targetDurationMinutes = const Value.absent(),
                Value<String> selectionConfigJson = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedPresetsCompanion(
                id: id,
                titleRu: titleRu,
                titleEn: titleEn,
                sessionMode: sessionMode,
                minCefrLevel: minCefrLevel,
                recommendedForLevelsJson: recommendedForLevelsJson,
                interestCodesJson: interestCodesJson,
                targetDurationMinutes: targetDurationMinutes,
                selectionConfigJson: selectionConfigJson,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                required String titleRu,
                required String titleEn,
                required String sessionMode,
                required String minCefrLevel,
                Value<String> recommendedForLevelsJson = const Value.absent(),
                Value<String> interestCodesJson = const Value.absent(),
                required int targetDurationMinutes,
                Value<String> selectionConfigJson = const Value.absent(),
                required int updatedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => CachedPresetsCompanion.insert(
                id: id,
                titleRu: titleRu,
                titleEn: titleEn,
                sessionMode: sessionMode,
                minCefrLevel: minCefrLevel,
                recommendedForLevelsJson: recommendedForLevelsJson,
                interestCodesJson: interestCodesJson,
                targetDurationMinutes: targetDurationMinutes,
                selectionConfigJson: selectionConfigJson,
                updatedAtMs: updatedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<CachedPresets, CachedPreset>(table),
                  BaseReferences<_$AppDatabase, CachedPresets, CachedPreset>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $CachedPresetsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      CachedPresets,
      CachedPreset,
      $CachedPresetsFilterComposer,
      $CachedPresetsOrderingComposer,
      $CachedPresetsAnnotationComposer,
      $CachedPresetsCreateCompanionBuilder,
      $CachedPresetsUpdateCompanionBuilder,
      (
        CachedPreset,
        BaseReferences<_$AppDatabase, CachedPresets, CachedPreset>,
      ),
      CachedPreset,
      PrefetchHooks Function()
    >;
typedef $CachedReadingPassagesCreateCompanionBuilder =
    CachedReadingPassagesCompanion Function({
      Value<String?> id,
      required String sourceTestId,
      required int passageNumber,
      required String title,
      Value<String> subtitle,
      required String bodyText,
      Value<String> paragraphsJson,
      required int wordCount,
      required int estimatedMinutes,
      required String primaryInterest,
      Value<String> interestCodesJson,
      Value<String> subtopicsJson,
      required String cefrLevel,
      required int difficultyElo,
      required int updatedAtMs,
      Value<String> localStatus,
      Value<String?> localSessionId,
      Value<String> localAnswersJson,
      Value<int> localElapsedSeconds,
      Value<double?> localLastAccuracyRatio,
      Value<int?> localCompletedAtMs,
      Value<int> rowid,
    });
typedef $CachedReadingPassagesUpdateCompanionBuilder =
    CachedReadingPassagesCompanion Function({
      Value<String?> id,
      Value<String> sourceTestId,
      Value<int> passageNumber,
      Value<String> title,
      Value<String> subtitle,
      Value<String> bodyText,
      Value<String> paragraphsJson,
      Value<int> wordCount,
      Value<int> estimatedMinutes,
      Value<String> primaryInterest,
      Value<String> interestCodesJson,
      Value<String> subtopicsJson,
      Value<String> cefrLevel,
      Value<int> difficultyElo,
      Value<int> updatedAtMs,
      Value<String> localStatus,
      Value<String?> localSessionId,
      Value<String> localAnswersJson,
      Value<int> localElapsedSeconds,
      Value<double?> localLastAccuracyRatio,
      Value<int?> localCompletedAtMs,
      Value<int> rowid,
    });

final class $CachedReadingPassagesReferences
    extends
        BaseReferences<
          _$AppDatabase,
          CachedReadingPassages,
          CachedReadingPassage
        > {
  $CachedReadingPassagesReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<CachedReadingGroups, List<CachedReadingGroup>>
  _cachedReadingGroupsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.cachedReadingGroups,
        aliasName:
            'cached_reading_passages__id__cached_reading_groups__passage_id',
      );

  $CachedReadingGroupsProcessedTableManager get cachedReadingGroupsRefs {
    final manager = $CachedReadingGroupsTableManager(
      $_db,
      $_db.cachedReadingGroups,
    ).filter((f) => f.passageId.id.sqlEquals($_itemColumn<String>('id')));

    final cache = $_typedResult.readTableOrNull(
      _cachedReadingGroupsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $CachedReadingPassagesFilterComposer
    extends Composer<_$AppDatabase, CachedReadingPassages> {
  $CachedReadingPassagesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceTestId => $composableBuilder(
    column: $table.sourceTestId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get passageNumber => $composableBuilder(
    column: $table.passageNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bodyText => $composableBuilder(
    column: $table.bodyText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paragraphsJson => $composableBuilder(
    column: $table.paragraphsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wordCount => $composableBuilder(
    column: $table.wordCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get estimatedMinutes => $composableBuilder(
    column: $table.estimatedMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get primaryInterest => $composableBuilder(
    column: $table.primaryInterest,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get interestCodesJson => $composableBuilder(
    column: $table.interestCodesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get subtopicsJson => $composableBuilder(
    column: $table.subtopicsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cefrLevel => $composableBuilder(
    column: $table.cefrLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get difficultyElo => $composableBuilder(
    column: $table.difficultyElo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localStatus => $composableBuilder(
    column: $table.localStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localSessionId => $composableBuilder(
    column: $table.localSessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localAnswersJson => $composableBuilder(
    column: $table.localAnswersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localElapsedSeconds => $composableBuilder(
    column: $table.localElapsedSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get localLastAccuracyRatio => $composableBuilder(
    column: $table.localLastAccuracyRatio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localCompletedAtMs => $composableBuilder(
    column: $table.localCompletedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> cachedReadingGroupsRefs(
    Expression<bool> Function($CachedReadingGroupsFilterComposer f) f,
  ) {
    final $CachedReadingGroupsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cachedReadingGroups,
      getReferencedColumn: (t) => t.passageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedReadingGroupsFilterComposer(
            $db: $db,
            $table: $db.cachedReadingGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $CachedReadingPassagesOrderingComposer
    extends Composer<_$AppDatabase, CachedReadingPassages> {
  $CachedReadingPassagesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceTestId => $composableBuilder(
    column: $table.sourceTestId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get passageNumber => $composableBuilder(
    column: $table.passageNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtitle => $composableBuilder(
    column: $table.subtitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bodyText => $composableBuilder(
    column: $table.bodyText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paragraphsJson => $composableBuilder(
    column: $table.paragraphsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wordCount => $composableBuilder(
    column: $table.wordCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get estimatedMinutes => $composableBuilder(
    column: $table.estimatedMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get primaryInterest => $composableBuilder(
    column: $table.primaryInterest,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get interestCodesJson => $composableBuilder(
    column: $table.interestCodesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get subtopicsJson => $composableBuilder(
    column: $table.subtopicsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cefrLevel => $composableBuilder(
    column: $table.cefrLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get difficultyElo => $composableBuilder(
    column: $table.difficultyElo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localStatus => $composableBuilder(
    column: $table.localStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localSessionId => $composableBuilder(
    column: $table.localSessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localAnswersJson => $composableBuilder(
    column: $table.localAnswersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localElapsedSeconds => $composableBuilder(
    column: $table.localElapsedSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get localLastAccuracyRatio => $composableBuilder(
    column: $table.localLastAccuracyRatio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localCompletedAtMs => $composableBuilder(
    column: $table.localCompletedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $CachedReadingPassagesAnnotationComposer
    extends Composer<_$AppDatabase, CachedReadingPassages> {
  $CachedReadingPassagesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sourceTestId => $composableBuilder(
    column: $table.sourceTestId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get passageNumber => $composableBuilder(
    column: $table.passageNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get subtitle =>
      $composableBuilder(column: $table.subtitle, builder: (column) => column);

  GeneratedColumn<String> get bodyText =>
      $composableBuilder(column: $table.bodyText, builder: (column) => column);

  GeneratedColumn<String> get paragraphsJson => $composableBuilder(
    column: $table.paragraphsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get wordCount =>
      $composableBuilder(column: $table.wordCount, builder: (column) => column);

  GeneratedColumn<int> get estimatedMinutes => $composableBuilder(
    column: $table.estimatedMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get primaryInterest => $composableBuilder(
    column: $table.primaryInterest,
    builder: (column) => column,
  );

  GeneratedColumn<String> get interestCodesJson => $composableBuilder(
    column: $table.interestCodesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get subtopicsJson => $composableBuilder(
    column: $table.subtopicsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cefrLevel =>
      $composableBuilder(column: $table.cefrLevel, builder: (column) => column);

  GeneratedColumn<int> get difficultyElo => $composableBuilder(
    column: $table.difficultyElo,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localStatus => $composableBuilder(
    column: $table.localStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localSessionId => $composableBuilder(
    column: $table.localSessionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localAnswersJson => $composableBuilder(
    column: $table.localAnswersJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get localElapsedSeconds => $composableBuilder(
    column: $table.localElapsedSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<double> get localLastAccuracyRatio => $composableBuilder(
    column: $table.localLastAccuracyRatio,
    builder: (column) => column,
  );

  GeneratedColumn<int> get localCompletedAtMs => $composableBuilder(
    column: $table.localCompletedAtMs,
    builder: (column) => column,
  );

  Expression<T> cachedReadingGroupsRefs<T extends Object>(
    Expression<T> Function($CachedReadingGroupsAnnotationComposer a) f,
  ) {
    final $CachedReadingGroupsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cachedReadingGroups,
      getReferencedColumn: (t) => t.passageId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedReadingGroupsAnnotationComposer(
            $db: $db,
            $table: $db.cachedReadingGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $CachedReadingPassagesTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          CachedReadingPassages,
          CachedReadingPassage,
          $CachedReadingPassagesFilterComposer,
          $CachedReadingPassagesOrderingComposer,
          $CachedReadingPassagesAnnotationComposer,
          $CachedReadingPassagesCreateCompanionBuilder,
          $CachedReadingPassagesUpdateCompanionBuilder,
          (CachedReadingPassage, $CachedReadingPassagesReferences),
          CachedReadingPassage,
          PrefetchHooks Function({bool cachedReadingGroupsRefs})
        > {
  $CachedReadingPassagesTableManager(
    _$AppDatabase db,
    CachedReadingPassages table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CachedReadingPassagesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $CachedReadingPassagesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $CachedReadingPassagesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                Value<String> sourceTestId = const Value.absent(),
                Value<int> passageNumber = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> subtitle = const Value.absent(),
                Value<String> bodyText = const Value.absent(),
                Value<String> paragraphsJson = const Value.absent(),
                Value<int> wordCount = const Value.absent(),
                Value<int> estimatedMinutes = const Value.absent(),
                Value<String> primaryInterest = const Value.absent(),
                Value<String> interestCodesJson = const Value.absent(),
                Value<String> subtopicsJson = const Value.absent(),
                Value<String> cefrLevel = const Value.absent(),
                Value<int> difficultyElo = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<String> localStatus = const Value.absent(),
                Value<String?> localSessionId = const Value.absent(),
                Value<String> localAnswersJson = const Value.absent(),
                Value<int> localElapsedSeconds = const Value.absent(),
                Value<double?> localLastAccuracyRatio = const Value.absent(),
                Value<int?> localCompletedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedReadingPassagesCompanion(
                id: id,
                sourceTestId: sourceTestId,
                passageNumber: passageNumber,
                title: title,
                subtitle: subtitle,
                bodyText: bodyText,
                paragraphsJson: paragraphsJson,
                wordCount: wordCount,
                estimatedMinutes: estimatedMinutes,
                primaryInterest: primaryInterest,
                interestCodesJson: interestCodesJson,
                subtopicsJson: subtopicsJson,
                cefrLevel: cefrLevel,
                difficultyElo: difficultyElo,
                updatedAtMs: updatedAtMs,
                localStatus: localStatus,
                localSessionId: localSessionId,
                localAnswersJson: localAnswersJson,
                localElapsedSeconds: localElapsedSeconds,
                localLastAccuracyRatio: localLastAccuracyRatio,
                localCompletedAtMs: localCompletedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                required String sourceTestId,
                required int passageNumber,
                required String title,
                Value<String> subtitle = const Value.absent(),
                required String bodyText,
                Value<String> paragraphsJson = const Value.absent(),
                required int wordCount,
                required int estimatedMinutes,
                required String primaryInterest,
                Value<String> interestCodesJson = const Value.absent(),
                Value<String> subtopicsJson = const Value.absent(),
                required String cefrLevel,
                required int difficultyElo,
                required int updatedAtMs,
                Value<String> localStatus = const Value.absent(),
                Value<String?> localSessionId = const Value.absent(),
                Value<String> localAnswersJson = const Value.absent(),
                Value<int> localElapsedSeconds = const Value.absent(),
                Value<double?> localLastAccuracyRatio = const Value.absent(),
                Value<int?> localCompletedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedReadingPassagesCompanion.insert(
                id: id,
                sourceTestId: sourceTestId,
                passageNumber: passageNumber,
                title: title,
                subtitle: subtitle,
                bodyText: bodyText,
                paragraphsJson: paragraphsJson,
                wordCount: wordCount,
                estimatedMinutes: estimatedMinutes,
                primaryInterest: primaryInterest,
                interestCodesJson: interestCodesJson,
                subtopicsJson: subtopicsJson,
                cefrLevel: cefrLevel,
                difficultyElo: difficultyElo,
                updatedAtMs: updatedAtMs,
                localStatus: localStatus,
                localSessionId: localSessionId,
                localAnswersJson: localAnswersJson,
                localElapsedSeconds: localElapsedSeconds,
                localLastAccuracyRatio: localLastAccuracyRatio,
                localCompletedAtMs: localCompletedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<CachedReadingPassages, CachedReadingPassage>(
                    table,
                  ),
                  $CachedReadingPassagesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({cachedReadingGroupsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (cachedReadingGroupsRefs) db.cachedReadingGroups,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (cachedReadingGroupsRefs)
                    await $_getPrefetchedDataByColumns<
                      CachedReadingPassage,
                      CachedReadingPassages,
                      CachedReadingGroup,
                      CachedReadingGroups
                    >(
                      currentTable: table,
                      referencedTable: $CachedReadingPassagesReferences
                          ._cachedReadingGroupsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $CachedReadingPassagesReferences(
                            db,
                            table,
                            p0,
                          ).cachedReadingGroupsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'passage_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $CachedReadingPassagesProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      CachedReadingPassages,
      CachedReadingPassage,
      $CachedReadingPassagesFilterComposer,
      $CachedReadingPassagesOrderingComposer,
      $CachedReadingPassagesAnnotationComposer,
      $CachedReadingPassagesCreateCompanionBuilder,
      $CachedReadingPassagesUpdateCompanionBuilder,
      (CachedReadingPassage, $CachedReadingPassagesReferences),
      CachedReadingPassage,
      PrefetchHooks Function({bool cachedReadingGroupsRefs})
    >;
typedef $CachedReadingGroupsCreateCompanionBuilder =
    CachedReadingGroupsCompanion Function({
      Value<String?> id,
      required String passageId,
      required int sortOrder,
      required String questionType,
      Value<String> selectionMode,
      required String instruction,
      Value<String?> contextTitle,
      Value<String?> contextText,
      Value<int> hasWordBank,
      Value<int> requiresMedia,
      Value<String> mediaStatus,
      Value<String> optionsJson,
      Value<int> rowid,
    });
typedef $CachedReadingGroupsUpdateCompanionBuilder =
    CachedReadingGroupsCompanion Function({
      Value<String?> id,
      Value<String> passageId,
      Value<int> sortOrder,
      Value<String> questionType,
      Value<String> selectionMode,
      Value<String> instruction,
      Value<String?> contextTitle,
      Value<String?> contextText,
      Value<int> hasWordBank,
      Value<int> requiresMedia,
      Value<String> mediaStatus,
      Value<String> optionsJson,
      Value<int> rowid,
    });

final class $CachedReadingGroupsReferences
    extends
        BaseReferences<_$AppDatabase, CachedReadingGroups, CachedReadingGroup> {
  $CachedReadingGroupsReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static CachedReadingPassages _passageIdTable(_$AppDatabase db) =>
      db.cachedReadingPassages.createAlias(
        'cached_reading_groups__passage_id__cached_reading_passages__id',
      );

  $CachedReadingPassagesProcessedTableManager get passageId {
    final $_column = $_itemColumn<String>('passage_id')!;

    final manager = $CachedReadingPassagesTableManager(
      $_db,
      $_db.cachedReadingPassages,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_passageIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    CachedReadingQuestions,
    List<CachedReadingQuestion>
  >
  _cachedReadingQuestionsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.cachedReadingQuestions,
        aliasName:
            'cached_reading_groups__id__cached_reading_questions__group_id',
      );

  $CachedReadingQuestionsProcessedTableManager get cachedReadingQuestionsRefs {
    final manager = $CachedReadingQuestionsTableManager(
      $_db,
      $_db.cachedReadingQuestions,
    ).filter((f) => f.groupId.id.sqlEquals($_itemColumn<String>('id')));

    final cache = $_typedResult.readTableOrNull(
      _cachedReadingQuestionsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $CachedReadingGroupsFilterComposer
    extends Composer<_$AppDatabase, CachedReadingGroups> {
  $CachedReadingGroupsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get questionType => $composableBuilder(
    column: $table.questionType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get selectionMode => $composableBuilder(
    column: $table.selectionMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get instruction => $composableBuilder(
    column: $table.instruction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contextTitle => $composableBuilder(
    column: $table.contextTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contextText => $composableBuilder(
    column: $table.contextText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hasWordBank => $composableBuilder(
    column: $table.hasWordBank,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get requiresMedia => $composableBuilder(
    column: $table.requiresMedia,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mediaStatus => $composableBuilder(
    column: $table.mediaStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnFilters(column),
  );

  $CachedReadingPassagesFilterComposer get passageId {
    final $CachedReadingPassagesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.passageId,
      referencedTable: $db.cachedReadingPassages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedReadingPassagesFilterComposer(
            $db: $db,
            $table: $db.cachedReadingPassages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> cachedReadingQuestionsRefs(
    Expression<bool> Function($CachedReadingQuestionsFilterComposer f) f,
  ) {
    final $CachedReadingQuestionsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cachedReadingQuestions,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedReadingQuestionsFilterComposer(
            $db: $db,
            $table: $db.cachedReadingQuestions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $CachedReadingGroupsOrderingComposer
    extends Composer<_$AppDatabase, CachedReadingGroups> {
  $CachedReadingGroupsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get questionType => $composableBuilder(
    column: $table.questionType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get selectionMode => $composableBuilder(
    column: $table.selectionMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get instruction => $composableBuilder(
    column: $table.instruction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contextTitle => $composableBuilder(
    column: $table.contextTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contextText => $composableBuilder(
    column: $table.contextText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hasWordBank => $composableBuilder(
    column: $table.hasWordBank,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get requiresMedia => $composableBuilder(
    column: $table.requiresMedia,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mediaStatus => $composableBuilder(
    column: $table.mediaStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  $CachedReadingPassagesOrderingComposer get passageId {
    final $CachedReadingPassagesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.passageId,
      referencedTable: $db.cachedReadingPassages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedReadingPassagesOrderingComposer(
            $db: $db,
            $table: $db.cachedReadingPassages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $CachedReadingGroupsAnnotationComposer
    extends Composer<_$AppDatabase, CachedReadingGroups> {
  $CachedReadingGroupsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get questionType => $composableBuilder(
    column: $table.questionType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get selectionMode => $composableBuilder(
    column: $table.selectionMode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get instruction => $composableBuilder(
    column: $table.instruction,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contextTitle => $composableBuilder(
    column: $table.contextTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contextText => $composableBuilder(
    column: $table.contextText,
    builder: (column) => column,
  );

  GeneratedColumn<int> get hasWordBank => $composableBuilder(
    column: $table.hasWordBank,
    builder: (column) => column,
  );

  GeneratedColumn<int> get requiresMedia => $composableBuilder(
    column: $table.requiresMedia,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mediaStatus => $composableBuilder(
    column: $table.mediaStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => column,
  );

  $CachedReadingPassagesAnnotationComposer get passageId {
    final $CachedReadingPassagesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.passageId,
      referencedTable: $db.cachedReadingPassages,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedReadingPassagesAnnotationComposer(
            $db: $db,
            $table: $db.cachedReadingPassages,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> cachedReadingQuestionsRefs<T extends Object>(
    Expression<T> Function($CachedReadingQuestionsAnnotationComposer a) f,
  ) {
    final $CachedReadingQuestionsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cachedReadingQuestions,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedReadingQuestionsAnnotationComposer(
            $db: $db,
            $table: $db.cachedReadingQuestions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $CachedReadingGroupsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          CachedReadingGroups,
          CachedReadingGroup,
          $CachedReadingGroupsFilterComposer,
          $CachedReadingGroupsOrderingComposer,
          $CachedReadingGroupsAnnotationComposer,
          $CachedReadingGroupsCreateCompanionBuilder,
          $CachedReadingGroupsUpdateCompanionBuilder,
          (CachedReadingGroup, $CachedReadingGroupsReferences),
          CachedReadingGroup,
          PrefetchHooks Function({
            bool passageId,
            bool cachedReadingQuestionsRefs,
          })
        > {
  $CachedReadingGroupsTableManager(_$AppDatabase db, CachedReadingGroups table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CachedReadingGroupsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $CachedReadingGroupsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $CachedReadingGroupsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                Value<String> passageId = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String> questionType = const Value.absent(),
                Value<String> selectionMode = const Value.absent(),
                Value<String> instruction = const Value.absent(),
                Value<String?> contextTitle = const Value.absent(),
                Value<String?> contextText = const Value.absent(),
                Value<int> hasWordBank = const Value.absent(),
                Value<int> requiresMedia = const Value.absent(),
                Value<String> mediaStatus = const Value.absent(),
                Value<String> optionsJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedReadingGroupsCompanion(
                id: id,
                passageId: passageId,
                sortOrder: sortOrder,
                questionType: questionType,
                selectionMode: selectionMode,
                instruction: instruction,
                contextTitle: contextTitle,
                contextText: contextText,
                hasWordBank: hasWordBank,
                requiresMedia: requiresMedia,
                mediaStatus: mediaStatus,
                optionsJson: optionsJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                required String passageId,
                required int sortOrder,
                required String questionType,
                Value<String> selectionMode = const Value.absent(),
                required String instruction,
                Value<String?> contextTitle = const Value.absent(),
                Value<String?> contextText = const Value.absent(),
                Value<int> hasWordBank = const Value.absent(),
                Value<int> requiresMedia = const Value.absent(),
                Value<String> mediaStatus = const Value.absent(),
                Value<String> optionsJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedReadingGroupsCompanion.insert(
                id: id,
                passageId: passageId,
                sortOrder: sortOrder,
                questionType: questionType,
                selectionMode: selectionMode,
                instruction: instruction,
                contextTitle: contextTitle,
                contextText: contextText,
                hasWordBank: hasWordBank,
                requiresMedia: requiresMedia,
                mediaStatus: mediaStatus,
                optionsJson: optionsJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<CachedReadingGroups, CachedReadingGroup>(table),
                  $CachedReadingGroupsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({passageId = false, cachedReadingQuestionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (cachedReadingQuestionsRefs) db.cachedReadingQuestions,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (passageId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.passageId,
                            referencedTable: $CachedReadingGroupsReferences
                                ._passageIdTable(db),
                            referencedColumn: $CachedReadingGroupsReferences
                                ._passageIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (cachedReadingQuestionsRefs)
                        await $_getPrefetchedDataByColumns<
                          CachedReadingGroup,
                          CachedReadingGroups,
                          CachedReadingQuestion,
                          CachedReadingQuestions
                        >(
                          currentTable: table,
                          referencedTable: $CachedReadingGroupsReferences
                              ._cachedReadingQuestionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $CachedReadingGroupsReferences(
                                db,
                                table,
                                p0,
                              ).cachedReadingQuestionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'group_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $CachedReadingGroupsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      CachedReadingGroups,
      CachedReadingGroup,
      $CachedReadingGroupsFilterComposer,
      $CachedReadingGroupsOrderingComposer,
      $CachedReadingGroupsAnnotationComposer,
      $CachedReadingGroupsCreateCompanionBuilder,
      $CachedReadingGroupsUpdateCompanionBuilder,
      (CachedReadingGroup, $CachedReadingGroupsReferences),
      CachedReadingGroup,
      PrefetchHooks Function({bool passageId, bool cachedReadingQuestionsRefs})
    >;
typedef $CachedReadingQuestionsCreateCompanionBuilder =
    CachedReadingQuestionsCompanion Function({
      Value<String?> id,
      required String groupId,
      required int questionNumber,
      required String promptText,
      Value<String?> optionsJson,
      Value<String> answerKeyJson,
      Value<String?> explanation,
      required String cefrLevel,
      required int difficultyElo,
      Value<int> rowid,
    });
typedef $CachedReadingQuestionsUpdateCompanionBuilder =
    CachedReadingQuestionsCompanion Function({
      Value<String?> id,
      Value<String> groupId,
      Value<int> questionNumber,
      Value<String> promptText,
      Value<String?> optionsJson,
      Value<String> answerKeyJson,
      Value<String?> explanation,
      Value<String> cefrLevel,
      Value<int> difficultyElo,
      Value<int> rowid,
    });

final class $CachedReadingQuestionsReferences
    extends
        BaseReferences<
          _$AppDatabase,
          CachedReadingQuestions,
          CachedReadingQuestion
        > {
  $CachedReadingQuestionsReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static CachedReadingGroups _groupIdTable(_$AppDatabase db) =>
      db.cachedReadingGroups.createAlias(
        'cached_reading_questions__group_id__cached_reading_groups__id',
      );

  $CachedReadingGroupsProcessedTableManager get groupId {
    final $_column = $_itemColumn<String>('group_id')!;

    final manager = $CachedReadingGroupsTableManager(
      $_db,
      $_db.cachedReadingGroups,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_groupIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $CachedReadingQuestionsFilterComposer
    extends Composer<_$AppDatabase, CachedReadingQuestions> {
  $CachedReadingQuestionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get questionNumber => $composableBuilder(
    column: $table.questionNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get promptText => $composableBuilder(
    column: $table.promptText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get answerKeyJson => $composableBuilder(
    column: $table.answerKeyJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cefrLevel => $composableBuilder(
    column: $table.cefrLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get difficultyElo => $composableBuilder(
    column: $table.difficultyElo,
    builder: (column) => ColumnFilters(column),
  );

  $CachedReadingGroupsFilterComposer get groupId {
    final $CachedReadingGroupsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.cachedReadingGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedReadingGroupsFilterComposer(
            $db: $db,
            $table: $db.cachedReadingGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $CachedReadingQuestionsOrderingComposer
    extends Composer<_$AppDatabase, CachedReadingQuestions> {
  $CachedReadingQuestionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get questionNumber => $composableBuilder(
    column: $table.questionNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get promptText => $composableBuilder(
    column: $table.promptText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get answerKeyJson => $composableBuilder(
    column: $table.answerKeyJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cefrLevel => $composableBuilder(
    column: $table.cefrLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get difficultyElo => $composableBuilder(
    column: $table.difficultyElo,
    builder: (column) => ColumnOrderings(column),
  );

  $CachedReadingGroupsOrderingComposer get groupId {
    final $CachedReadingGroupsOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.cachedReadingGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedReadingGroupsOrderingComposer(
            $db: $db,
            $table: $db.cachedReadingGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $CachedReadingQuestionsAnnotationComposer
    extends Composer<_$AppDatabase, CachedReadingQuestions> {
  $CachedReadingQuestionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get questionNumber => $composableBuilder(
    column: $table.questionNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get promptText => $composableBuilder(
    column: $table.promptText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get optionsJson => $composableBuilder(
    column: $table.optionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get answerKeyJson => $composableBuilder(
    column: $table.answerKeyJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get explanation => $composableBuilder(
    column: $table.explanation,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cefrLevel =>
      $composableBuilder(column: $table.cefrLevel, builder: (column) => column);

  GeneratedColumn<int> get difficultyElo => $composableBuilder(
    column: $table.difficultyElo,
    builder: (column) => column,
  );

  $CachedReadingGroupsAnnotationComposer get groupId {
    final $CachedReadingGroupsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.cachedReadingGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CachedReadingGroupsAnnotationComposer(
            $db: $db,
            $table: $db.cachedReadingGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $CachedReadingQuestionsTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          CachedReadingQuestions,
          CachedReadingQuestion,
          $CachedReadingQuestionsFilterComposer,
          $CachedReadingQuestionsOrderingComposer,
          $CachedReadingQuestionsAnnotationComposer,
          $CachedReadingQuestionsCreateCompanionBuilder,
          $CachedReadingQuestionsUpdateCompanionBuilder,
          (CachedReadingQuestion, $CachedReadingQuestionsReferences),
          CachedReadingQuestion,
          PrefetchHooks Function({bool groupId})
        > {
  $CachedReadingQuestionsTableManager(
    _$AppDatabase db,
    CachedReadingQuestions table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CachedReadingQuestionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $CachedReadingQuestionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $CachedReadingQuestionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                Value<String> groupId = const Value.absent(),
                Value<int> questionNumber = const Value.absent(),
                Value<String> promptText = const Value.absent(),
                Value<String?> optionsJson = const Value.absent(),
                Value<String> answerKeyJson = const Value.absent(),
                Value<String?> explanation = const Value.absent(),
                Value<String> cefrLevel = const Value.absent(),
                Value<int> difficultyElo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedReadingQuestionsCompanion(
                id: id,
                groupId: groupId,
                questionNumber: questionNumber,
                promptText: promptText,
                optionsJson: optionsJson,
                answerKeyJson: answerKeyJson,
                explanation: explanation,
                cefrLevel: cefrLevel,
                difficultyElo: difficultyElo,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String?> id = const Value.absent(),
                required String groupId,
                required int questionNumber,
                required String promptText,
                Value<String?> optionsJson = const Value.absent(),
                Value<String> answerKeyJson = const Value.absent(),
                Value<String?> explanation = const Value.absent(),
                required String cefrLevel,
                required int difficultyElo,
                Value<int> rowid = const Value.absent(),
              }) => CachedReadingQuestionsCompanion.insert(
                id: id,
                groupId: groupId,
                questionNumber: questionNumber,
                promptText: promptText,
                optionsJson: optionsJson,
                answerKeyJson: answerKeyJson,
                explanation: explanation,
                cefrLevel: cefrLevel,
                difficultyElo: difficultyElo,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<CachedReadingQuestions, CachedReadingQuestion>(
                    table,
                  ),
                  $CachedReadingQuestionsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({groupId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (groupId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.groupId,
                        referencedTable: $CachedReadingQuestionsReferences
                            ._groupIdTable(db),
                        referencedColumn: $CachedReadingQuestionsReferences
                            ._groupIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $CachedReadingQuestionsProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      CachedReadingQuestions,
      CachedReadingQuestion,
      $CachedReadingQuestionsFilterComposer,
      $CachedReadingQuestionsOrderingComposer,
      $CachedReadingQuestionsAnnotationComposer,
      $CachedReadingQuestionsCreateCompanionBuilder,
      $CachedReadingQuestionsUpdateCompanionBuilder,
      (CachedReadingQuestion, $CachedReadingQuestionsReferences),
      CachedReadingQuestion,
      PrefetchHooks Function({bool groupId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $LocalUserProfileTableManager get localUserProfile =>
      $LocalUserProfileTableManager(_db, _db.localUserProfile);
  $LocalVocabItemsTableManager get localVocabItems =>
      $LocalVocabItemsTableManager(_db, _db.localVocabItems);
  $CachedKnowledgeNodesTableManager get cachedKnowledgeNodes =>
      $CachedKnowledgeNodesTableManager(_db, _db.cachedKnowledgeNodes);
  $CachedKnowledgePrerequisitesTableManager get cachedKnowledgePrerequisites =>
      $CachedKnowledgePrerequisitesTableManager(
        _db,
        _db.cachedKnowledgePrerequisites,
      );
  $LocalKnowledgeMasteryTableManager get localKnowledgeMastery =>
      $LocalKnowledgeMasteryTableManager(_db, _db.localKnowledgeMastery);
  $CachedExercisesTableManager get cachedExercises =>
      $CachedExercisesTableManager(_db, _db.cachedExercises);
  $LocalLessonSessionsTableManager get localLessonSessions =>
      $LocalLessonSessionsTableManager(_db, _db.localLessonSessions);
  $LocalLessonSessionItemsTableManager get localLessonSessionItems =>
      $LocalLessonSessionItemsTableManager(_db, _db.localLessonSessionItems);
  $CachedQuestsTableManager get cachedQuests =>
      $CachedQuestsTableManager(_db, _db.cachedQuests);
  $CachedLeagueSnapshotTableManager get cachedLeagueSnapshot =>
      $CachedLeagueSnapshotTableManager(_db, _db.cachedLeagueSnapshot);
  $LocalCrdtCountersTableManager get localCrdtCounters =>
      $LocalCrdtCountersTableManager(_db, _db.localCrdtCounters);
  $OfflineMutationOutboxTableManager get offlineMutationOutbox =>
      $OfflineMutationOutboxTableManager(_db, _db.offlineMutationOutbox);
  $CachedPresetsTableManager get cachedPresets =>
      $CachedPresetsTableManager(_db, _db.cachedPresets);
  $CachedReadingPassagesTableManager get cachedReadingPassages =>
      $CachedReadingPassagesTableManager(_db, _db.cachedReadingPassages);
  $CachedReadingGroupsTableManager get cachedReadingGroups =>
      $CachedReadingGroupsTableManager(_db, _db.cachedReadingGroups);
  $CachedReadingQuestionsTableManager get cachedReadingQuestions =>
      $CachedReadingQuestionsTableManager(_db, _db.cachedReadingQuestions);
}
