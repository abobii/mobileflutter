class LeaderboardEntry {
  final String id;
  final String userId;
  final String? fullName;
  final String? email;
  final String displayName;
  final int totalPoints;
  final int completedQuests;
  final int rankPosition;
  final DateTime lastUpdated;
  final double percentageOfTotal;
  final String rankDisplay;

  LeaderboardEntry({
    required this.id,
    required this.userId,
    this.fullName,
    this.email,
    required this.displayName,
    required this.totalPoints,
    required this.completedQuests,
    required this.rankPosition,
    required this.lastUpdated,
    required this.percentageOfTotal,
    required this.rankDisplay,
  });

  factory LeaderboardEntry.fromMap(Map<String, dynamic> map) {
    // 1. Получаем основные поля
    final id = map['id'] as String;
    final userId = map['user_id'] as String;
    final fullName = map['full_name'] as String?;
    final email = map['email'] as String?;
    final totalPoints = (map['total_points'] as num).toInt();
    final completedQuests = (map['completed_quests'] as num).toInt();
    
    // 2. Получаем отображаемое имя в порядке приоритета:
    //    - display_name из представления (если есть)
    //    - full_name (если есть и не пустой)
    //    - часть email до @
    //    - "Игрок" + часть user_id
    String displayName;
    
    if (map['display_name'] != null && (map['display_name'] as String).isNotEmpty) {
      displayName = map['display_name'] as String;
    } else if (fullName != null && fullName.isNotEmpty) {
      displayName = fullName;
    } else if (email != null && email.isNotEmpty) {
      // Берем часть email до @
      final parts = email.split('@');
      displayName = parts.isNotEmpty ? parts[0] : 'Игрок';
    } else {
      // Берем первые 8 символов user_id
      final userIdStr = userId;
      displayName = 'Игрок ${userIdStr.length > 8 ? userIdStr.substring(0, 8) : userIdStr}';
    }
    
    // 3. Получаем ранг (из нескольких возможных полей)
    int rankPosition = 0;
    if (map['rank_position'] != null) {
      rankPosition = (map['rank_position'] as num).toInt();
    } else if (map['correct_rank'] != null) {
      rankPosition = (map['correct_rank'] as num).toInt();
    }
    
    // 4. Получаем дату последнего обновления
    DateTime lastUpdated;
    try {
      lastUpdated = DateTime.parse(map['last_updated'] as String);
    } catch (e) {
      print('⚠️ Error parsing last_updated: ${map['last_updated']}, using current time');
      lastUpdated = DateTime.now();
    }
    
    // 5. Получаем процент от общего количества очков
    double percentageOfTotal = 0.0;
    if (map['percentage_of_total'] != null) {
      percentageOfTotal = (map['percentage_of_total'] as num).toDouble();
    }
    
    // 6. Получаем отображение ранга (с эмодзи)
    String rankDisplay;
    if (map['rank_display'] != null && (map['rank_display'] as String).isNotEmpty) {
      rankDisplay = map['rank_display'] as String;
    } else {
      // Генерируем сами если нет в данных
      rankDisplay = _generateRankDisplay(rankPosition);
    }
    
    return LeaderboardEntry(
      id: id,
      userId: userId,
      fullName: fullName,
      email: email,
      displayName: displayName,
      totalPoints: totalPoints,
      completedQuests: completedQuests,
      rankPosition: rankPosition,
      lastUpdated: lastUpdated,
      percentageOfTotal: percentageOfTotal,
      rankDisplay: rankDisplay,
    );
  }

  static String _generateRankDisplay(int rank) {
    if (rank <= 0) return '-';
    switch (rank) {
      case 1: return '🥇';
      case 2: return '🥈';
      case 3: return '🥉';
      default: return '#$rank';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'full_name': fullName,
      'email': email,
      'display_name': displayName,
      'total_points': totalPoints,
      'completed_quests': completedQuests,
      'rank_position': rankPosition,
      'last_updated': lastUpdated.toIso8601String(),
      'percentage_of_total': percentageOfTotal,
      'rank_display': rankDisplay,
    };
  }

  // Дополнительные методы для удобства

  String get shortDisplayName {
    if (displayName.length <= 15) return displayName;
    return '${displayName.substring(0, 12)}...';
  }

  String get formattedPoints {
    return '$totalPoints очков';
  }

  String get formattedQuests {
    return '$completedQuests заданий';
  }

  String get formattedPercentage {
    return '${percentageOfTotal.toStringAsFixed(1)}%';
  }

  bool get isTopThree => rankPosition >= 1 && rankPosition <= 3;

  @override
  String toString() {
    return 'LeaderboardEntry{'
        'id: $id, '
        'displayName: $displayName, '
        'points: $totalPoints, '
        'rank: $rankPosition, '
        'quests: $completedQuests'
        '}';
  }

// Добавьте этот метод в класс LeaderboardEntry (после toString()):
LeaderboardEntry copyWith({
  String? id,
  String? userId,
  String? fullName,
  String? email,
  String? displayName,
  int? totalPoints,
  int? completedQuests,
  int? rankPosition,
  DateTime? lastUpdated,
  double? percentageOfTotal,
  String? rankDisplay,
}) {
  return LeaderboardEntry(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    fullName: fullName ?? this.fullName,
    email: email ?? this.email,
    displayName: displayName ?? this.displayName,
    totalPoints: totalPoints ?? this.totalPoints,
    completedQuests: completedQuests ?? this.completedQuests,
    rankPosition: rankPosition ?? this.rankPosition,
    lastUpdated: lastUpdated ?? this.lastUpdated,
    percentageOfTotal: percentageOfTotal ?? this.percentageOfTotal,
    rankDisplay: rankDisplay ?? this.rankDisplay,
  );
}
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LeaderboardEntry &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          userId == other.userId;

  @override
  int get hashCode => id.hashCode ^ userId.hashCode;
}