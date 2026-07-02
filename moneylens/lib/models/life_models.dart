class TimelineEvent {
  final String type;
  final String title;
  final String description;
  final double amount;
  final String date;
  final String icon;
  final String color;

  TimelineEvent.fromJson(Map<String, dynamic> json)
    : type = json['type'] ?? '',
      title = json['title'] ?? '',
      description = json['description'] ?? '',
      amount = (json['amount'] ?? 0).toDouble(),
      date = json['date'] ?? '',
      icon = json['icon'] ?? 'circle',
      color = json['color'] ?? '#6C63FF';
}

class TimelineMonth {
  final String month;
  final List<TimelineEvent> items;
  TimelineMonth.fromJson(Map<String, dynamic> json)
    : month = json['month'] ?? '',
      items = (json['items'] as List?)?.map((e) => TimelineEvent.fromJson(e)).toList() ?? [];
}

class TimelineData {
  final int year;
  final int totalEvents;
  final List<TimelineMonth> months;
  TimelineData.fromJson(Map<String, dynamic> json)
    : year = json['year'] ?? DateTime.now().year,
      totalEvents = json['totalEvents'] ?? 0,
      months = (json['months'] as List?)?.map((m) => TimelineMonth.fromJson(m)).toList() ?? [];
}

class JourneyStage {
  final String id;
  final String label;
  final String icon;
  final bool reached;
  final double progress;
  JourneyStage.fromJson(Map<String, dynamic> json)
    : id = json['id'] ?? '',
      label = json['label'] ?? '',
      icon = json['icon'] ?? 'circle',
      reached = json['reached'] ?? false,
      progress = (json['progress'] ?? 0).toDouble();
}

class JourneyData {
  final Map<String, dynamic> currentStage;
  final Map<String, dynamic>? nextMilestone;
  final double progressToNext;
  final double totalSavings;
  final double totalIncome;
  final List<JourneyStage> stages;
  final List<String> actionsNeeded;

  JourneyData.fromJson(Map<String, dynamic> json)
    : currentStage = json['currentStage'] ?? {},
      nextMilestone = json['nextMilestone'],
      progressToNext = (json['progressToNext'] ?? 0).toDouble(),
      totalSavings = (json['totalSavings'] ?? 0).toDouble(),
      totalIncome = (json['totalIncome'] ?? 0).toDouble(),
      stages = (json['stages'] as List?)?.map((s) => JourneyStage.fromJson(s)).toList() ?? [],
      actionsNeeded = List<String>.from(json['actionsNeeded'] ?? []);
}

class Achievement {
  final String badgeId;
  final String title;
  final String description;
  final String icon;
  final bool unlocked;
  final String? unlockedAt;
  final double progress;

  Achievement.fromJson(Map<String, dynamic> json)
    : badgeId = json['badgeId'] ?? '',
      title = json['title'] ?? '',
      description = json['description'] ?? '',
      icon = json['icon'] ?? 'emoji_events',
      unlocked = json['unlocked'] ?? false,
      unlockedAt = json['unlockedAt'],
      progress = (json['progress'] ?? 0).toDouble();
}

class AchievementData {
  final int total;
  final int unlocked;
  final List<Achievement> badges;
  AchievementData.fromJson(Map<String, dynamic> json)
    : total = json['total'] ?? 0,
      unlocked = json['unlocked'] ?? 0,
      badges = (json['badges'] as List?)?.map((b) => Achievement.fromJson(b)).toList() ?? [];
}

class MonthlyBreakdown {
  final String month;
  final double expenses;
  final double income;
  MonthlyBreakdown.fromJson(Map<String, dynamic> json)
    : month = json['month'] ?? '',
      expenses = (json['expenses'] ?? 0).toDouble(),
      income = (json['income'] ?? 0).toDouble();
}

class WrappedData {
  final int year;
  final double totalIncome;
  final double totalExpenses;
  final double savings;
  final double savingsRate;
  final int goalsCompleted;
  final int trips;
  final int investments;
  final double netWorthGrowth;
  final List<Map<String, dynamic>> topCategories;
  final String topIncomeSource;
  final Map<String, dynamic>? bestMonth;
  final Map<String, dynamic>? highestSavingsMonth;
  final double emergencyFund;
  final List<MonthlyBreakdown> monthlyBreakdown;
  final int transactionCount;

  WrappedData.fromJson(Map<String, dynamic> json)
    : year = json['year'] ?? DateTime.now().year,
      totalIncome = (json['totalIncome'] ?? 0).toDouble(),
      totalExpenses = (json['totalExpenses'] ?? 0).toDouble(),
      savings = (json['savings'] ?? 0).toDouble(),
      savingsRate = (json['savingsRate'] ?? 0).toDouble(),
      goalsCompleted = json['goalsCompleted'] ?? 0,
      trips = json['trips'] ?? 0,
      investments = json['investments'] ?? 0,
      netWorthGrowth = (json['netWorthGrowth'] ?? 0).toDouble(),
      topCategories = List<Map<String, dynamic>>.from(json['topCategories'] ?? []),
      topIncomeSource = json['topIncomeSource'] ?? 'N/A',
      bestMonth = json['bestMonth'],
      highestSavingsMonth = json['highestSavingsMonth'],
      emergencyFund = (json['emergencyFund'] ?? 0).toDouble(),
      monthlyBreakdown = (json['monthlyBreakdown'] as List?)?.map((m) => MonthlyBreakdown.fromJson(m)).toList() ?? [],
      transactionCount = json['transactionCount'] ?? 0;
}

class IdentityScore {
  final String label;
  final double value;
  final String icon;
  final String color;
  IdentityScore.fromJson(Map<String, dynamic> json)
    : label = json['label'] ?? '',
      value = (json['value'] ?? 0).toDouble(),
      icon = json['icon'] ?? 'star',
      color = json['color'] ?? '#6C63FF';
}

class IdentityData {
  final List<IdentityScore> scores;
  final String personality;
  final int totalBadges;
  IdentityData.fromJson(Map<String, dynamic> json)
    : scores = (json['scores'] as List?)?.map((s) => IdentityScore.fromJson(s)).toList() ?? [],
      personality = json['personality'] ?? 'Balanced Planner',
      totalBadges = json['totalBadges'] ?? 0;
}

class Dream {
  final int id;
  final String title;
  final String type;
  final double targetAmount;
  final double currentAmount;
  final String? targetDate;
  final String? emoji;
  final String? notes;
  final bool isCompleted;

  Dream.fromJson(Map<String, dynamic> json)
    : id = json['id'] ?? 0,
      title = json['title'] ?? '',
      type = json['type'] ?? '',
      targetAmount = (json['target_amount'] ?? 0).toDouble(),
      currentAmount = (json['current_amount'] ?? 0).toDouble(),
      targetDate = json['target_date'],
      emoji = json['emoji'],
      notes = json['notes'],
      isCompleted = json['is_completed'] ?? false;

  double get progress => targetAmount > 0 ? (currentAmount / targetAmount * 100).clamp(0, 100) : 0;
}

class Challenge {
  final int id;
  final String challengeId;
  final String title;
  final String description;
  final String type;
  final double target;
  final double progress;
  final bool isActive;
  final bool isCompleted;
  final String? reward;
  final String? endDate;

  Challenge.fromJson(Map<String, dynamic> json)
    : id = json['id'] ?? 0,
      challengeId = json['challenge_id'] ?? '',
      title = json['title'] ?? '',
      description = json['description'] ?? '',
      type = json['type'] ?? '',
      target = (json['target'] ?? 0).toDouble(),
      progress = (json['progress'] ?? 0).toDouble(),
      isActive = json['is_active'] ?? false,
      isCompleted = json['is_completed'] ?? false,
      reward = json['reward'],
      endDate = json['end_date'];
}

class FutureLetter {
  final String content;
  final Map<String, dynamic>? projection;
  final String? generatedAt;
  FutureLetter.fromJson(Map<String, dynamic> json)
    : content = json['content'] ?? '',
      projection = json['projection'],
      generatedAt = json['generatedAt'];
}

class FinancialMemory {
  final int id;
  final String type;
  final String title;
  final String? description;
  final double amount;
  final String? relatedDate;

  FinancialMemory.fromJson(Map<String, dynamic> json)
    : id = json['id'] ?? 0,
      type = json['type'] ?? '',
      title = json['title'] ?? '',
      description = json['description'],
      amount = (json['amount'] ?? 0).toDouble(),
      relatedDate = json['related_date'];
}
