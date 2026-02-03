import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile.dart';
import '../models/substance.dart';
import '../models/quest.dart';
import '../models/chemical_reaction.dart';
import '../models/leaderboard_entry.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;

  // ==================== РЕКОРДЫ И РЕЙТИНГ ====================

  Future<void> updateLeaderboard({
    required int points,
    required int completedQuests,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    try {
      print('📊 Updating leaderboard for user ${user.id}: $points points, $completedQuests quests');
      
      // Пробуем вызвать функцию upsert_leaderboard
      try {
        await _supabase.rpc('upsert_leaderboard', params: {
          'p_user_id': user.id,
          'p_points': points,
          'p_completed_quests': completedQuests,
        });
        print('✅ Leaderboard updated via function');
      } catch (e) {
        print('⚠️ Function call failed, trying direct upsert: $e');
        
        // Запасной вариант: прямая вставка/обновление
        await _supabase
            .from('leaderboard')
            .upsert({
              'user_id': user.id,
              'profile_id': user.id,
              'total_points': points,
              'completed_quests': completedQuests,
            }, onConflict: 'user_id');
        print('✅ Leaderboard updated via direct upsert');
      }
      
    } catch (e) {
      print('❌ Error updating leaderboard: $e');
    }
  }

  Future<List<LeaderboardEntry>> getLeaderboard({
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      print('📋 Getting leaderboard, limit: $limit, offset: $offset');
      
      // Получаем данные из представления (оно уже отсортировано по total_points DESC)
      final response = await _supabase
          .from('leaderboard_view')
          .select()
        
          .limit(limit)
          .range(offset, offset + limit - 1);

      final entries = (response as List)
          .map((item) => LeaderboardEntry.fromMap(item))
          .toList();

      print('✅ Got ${entries.length} leaderboard entries');
      
      // Отладочная информация
      for (final entry in entries) {
        print('   - ${entry.displayName}: ${entry.totalPoints} points, rank: ${entry.rankPosition}');
      }
      
      return entries;
    } catch (e) {
      print('❌ Error getting leaderboard: $e');
      
      // Запасной вариант: получаем из таблицы и сортируем вручную
      try {
        print('⚠️ Trying fallback method...');
        
        final allResponse = await _supabase
            .from('leaderboard')
            .select('''
              *,
              profiles:user_id (email, full_name)
            ''');
        
        final allEntries = (allResponse as List)
            .map((item) => _createLeaderboardEntryFromRaw(item))
            .toList();
        
        // Сортируем по убыванию очков
        allEntries.sort((a, b) => b.totalPoints.compareTo(a.totalPoints));
        
        // Присваиваем ранги
        for (int i = 0; i < allEntries.length; i++) {
          allEntries[i] = LeaderboardEntry(
            id: allEntries[i].id,
            userId: allEntries[i].userId,
            fullName: allEntries[i].fullName,
            email: allEntries[i].email,
            displayName: allEntries[i].displayName,
            totalPoints: allEntries[i].totalPoints,
            completedQuests: allEntries[i].completedQuests,
            rankPosition: i + 1,
            lastUpdated: allEntries[i].lastUpdated,
            percentageOfTotal: allEntries[i].percentageOfTotal,
            rankDisplay: _getRankDisplay(i + 1),
          );
        }
        
        return allEntries.skip(offset).take(limit).toList();
      } catch (e2) {
        print('❌ Error in fallback leaderboard: $e2');
        return [];
      }
    }
  }

  // Вспомогательный метод для создания записи из сырых данных
  LeaderboardEntry _createLeaderboardEntryFromRaw(Map<String, dynamic> item) {
    final profile = item['profiles'] as Map<String, dynamic>?;
    final email = profile?['email'] as String?;
    final fullName = profile?['full_name'] as String?;
    
    String displayName;
    if (fullName != null && fullName.isNotEmpty) {
      displayName = fullName;
    } else if (email != null) {
      displayName = email.split('@').first;
    } else {
      displayName = 'Игрок';
    }
    
    return LeaderboardEntry(
      id: item['id'] as String,
      userId: item['user_id'] as String,
      fullName: fullName,
      email: email,
      displayName: displayName,
      totalPoints: (item['total_points'] as num).toInt(),
      completedQuests: (item['completed_quests'] as num).toInt(),
      rankPosition: (item['rank_position'] as num?)?.toInt() ?? 0,
      lastUpdated: DateTime.parse(item['last_updated'] as String),
      percentageOfTotal: 0.0, // Не рассчитываем в запасном варианте
      rankDisplay: _getRankDisplay((item['rank_position'] as num?)?.toInt() ?? 0),
    );
  }

  String _getRankDisplay(int rank) {
    switch (rank) {
      case 1: return '🥇';
      case 2: return '🥈';
      case 3: return '🥉';
      default: return rank > 0 ? '#$rank' : '-';
    }
  }

  Future<int> getUserRank(String userId) async {
    try {
      print('📊 Getting rank for user $userId');
      
      // Получаем данные из представления
      final response = await _supabase
          .from('leaderboard_view')
          .select('rank_position')
          .eq('user_id', userId)
          .maybeSingle();

      if (response != null && response.isNotEmpty) {
        final rank = (response['rank_position'] as num?)?.toInt() ?? 0;
        print('✅ User rank: $rank');
        return rank;
      }
      
      print('⚠️ User not found in leaderboard_view, trying manual calculation...');
      
      // Если пользователя нет в представлении, вычисляем вручную
      final allEntries = await getLeaderboard(limit: 1000);
      final userEntry = allEntries.firstWhere(
        (entry) => entry.userId == userId,
        orElse: () => LeaderboardEntry(
          id: '',
          userId: userId,
          displayName: '',
          totalPoints: 0,
          completedQuests: 0,
          rankPosition: 0,
          lastUpdated: DateTime.now(),
          percentageOfTotal: 0.0,
          rankDisplay: '-',
          fullName: null,
          email: null,
        ),
      );
      
      return userEntry.rankPosition;
      
    } catch (e) {
      print('❌ Error getting user rank: $e');
      return 0;
    }
  }

  Future<LeaderboardEntry?> getUserLeaderboardEntry() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    try {
      final response = await _supabase
          .from('leaderboard_view')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();

      if (response != null && response.isNotEmpty) {
        return LeaderboardEntry.fromMap(response);
      }
      
      return null;
    } catch (e) {
      print('❌ Error getting user leaderboard entry: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>> getLeaderboardStats() async {
  try {
    print('📈 Getting leaderboard stats');
    
    // Получаем общую статистику - исправленная версия
    final totalPlayersResponse = await _supabase
        .from('leaderboard')
        .select();

    final totalPlayers = (totalPlayersResponse as List).length;

    // Получаем топ игрока
    final topPlayerResponse = await _supabase
        .from('leaderboard_view')
        .select()
        .limit(1)
        .maybeSingle();

    // Получаем среднее количество очков
    final pointsResponse = await _supabase
        .from('leaderboard')
        .select('total_points');

    double averagePoints = 0.0;
    if (pointsResponse.isNotEmpty) {
      final points = (pointsResponse as List)
          .map((item) => (item['total_points'] as num).toDouble())
          .toList();
      averagePoints = points.reduce((a, b) => a + b) / points.length;
    }

    final stats = {
      'totalPlayers': totalPlayers,
      'topPlayer': topPlayerResponse != null 
          ? LeaderboardEntry.fromMap(topPlayerResponse) 
          : null,
      'averagePoints': averagePoints,
    };
    
    print('✅ Leaderboard stats: totalPlayers=$totalPlayers, averagePoints=$averagePoints');
    
    return stats;
  } catch (e) {
    print('❌ Error getting leaderboard stats: $e');
    return {
      'totalPlayers': 0,
      'topPlayer': null,
      'averagePoints': 0.0,
    };
  }
}
  // ==================== СИНХРОНИЗАЦИЯ ДАННЫХ ====================

 Future<void> syncCurrentUserToLeaderboard() async {
  final user = _supabase.auth.currentUser;
  if (user == null) {
    print('⚠️ No user found for leaderboard sync');
    return;
  }

  try {
    print('🔄 Syncing current user to leaderboard...');
    
    // Получаем профиль пользователя
    final profile = await getUserProfile();
    if (profile == null) {
      print('⚠️ Profile not found for user ${user.id}');
      return;
    }
    
    // Получаем количество выполненных заданий
    final completedQuests = await getCompletedQuestIds();
    
    print('📊 User data: ${profile.points} points, ${completedQuests.length} quests');
    
    // Обновляем лидерборд
    await updateLeaderboard(
      points: profile.points,
      completedQuests: completedQuests.length,
    );
    
    // Даем время базе данных обновиться
    await Future.delayed(const Duration(milliseconds: 500));
    
    // Проверяем результат
    final check = await _supabase
        .from('leaderboard')
        .select('total_points, completed_quests')
        .eq('user_id', user.id)
        .maybeSingle();
    
    if (check != null) {
      print('✅ Current user synced to leaderboard: ${check['total_points']} points, ${check['completed_quests']} quests');
    } else {
      print('⚠️ User not found in leaderboard after sync');
    }
    
  } catch (e) {
    print('❌ Error syncing current user to leaderboard: $e');
  }
}

  Future<void> forceRefreshLeaderboard() async {
    try {
      print('🔄 Force refreshing leaderboard ranks...');
      
      // Этот запрос заставит триггер пересчитать ранги
      await _supabase
          .from('leaderboard')
          .update({'last_updated': DateTime.now().toIso8601String()})
          .neq('user_id', '00000000-0000-0000-0000-000000000000'); // Обновляем всех
      
      print('✅ Leaderboard ranks refreshed');
      
    } catch (e) {
      print('❌ Error refreshing leaderboard: $e');
    }
  }

  // ==================== ОСТАЛЬНЫЕ МЕТОДЫ (без изменений) ====================
  
  Future<User?> getCurrentUser() async {
    return _supabase.auth.currentUser;
  }

  Future<bool> isAuthenticated() async {
    return _supabase.auth.currentUser != null;
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  Stream<AuthState> get authStateChanges {
    return _supabase.auth.onAuthStateChange;
  }

  Future<UserProfile?> getUserProfile() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    try {
      final response = await _supabase
          .from('profiles')
          .select()
          .eq('id', user.id)
          .single();
      
      return UserProfile.fromMap(response);
    } catch (e) {
      print('Error getting user profile: $e');
      return null;
    }
  }

  Future<void> updateUserProfile({
    String? fullName,
    int? points,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    final updates = <String, dynamic>{};
    if (fullName != null) updates['full_name'] = fullName;
    if (points != null) updates['points'] = points;

    if (updates.isNotEmpty) {
      await _supabase
          .from('profiles')
          .update(updates)
          .eq('id', user.id);
    }
  }

  Future<List<Substance>> getAllSubstances() async {
    try {
      final response = await _supabase
          .from('substances')
          .select()
          .order('id');
      
      return (response as List)
          .map((item) => Substance.fromMap(item))
          .toList();
    } catch (e) {
      print('Error getting substances: $e');
      return [];
    }
  }

  Future<List<Quest>> getAllQuests() async {
    try {
      final response = await _supabase
          .from('quests')
          .select()
          .eq('is_active', true)
          .order('quest_order');
      
      return (response as List)
          .map((item) => Quest.fromMap(item))
          .toList();
    } catch (e) {
      print('Error getting quests: $e');
      return [];
    }
  }

  Future<List<ChemicalReaction>> getAllReactions() async {
    try {
      final response = await _supabase
          .from('reactions')
          .select()
          .order('id');
      
      return (response as List)
          .map((item) => ChemicalReaction.fromMap(item))
          .toList();
    } catch (e) {
      print('Error getting reactions: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> getUserProgress() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return {};

    try {
      final profile = await getUserProfile();
      
      final completedQuests = await _supabase
          .from('user_progress')
          .select('quest_id')
          .eq('user_id', user.id);

      final questIds = (completedQuests as List)
          .map((item) => item['quest_id'] as int)
          .toList();

      return {
        'points': profile?.points ?? 0,
        'completedQuests': questIds,
      };
    } catch (e) {
      print('Error getting user progress: $e');
      return {};
    }
  }

  Future<void> completeQuest({
    required int questId,
    required int points,
    String? usedMasses,
    double? efficiency,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    try {
      await _supabase.from('user_progress').insert({
        'user_id': user.id,
        'quest_id': questId,
        'obtained_points': points,
        'used_masses': usedMasses,
        'efficiency': efficiency,
      });

      final profile = await getUserProfile();
      final currentPoints = profile?.points ?? 0;
      final newPoints = currentPoints + points;

      await updateUserProfile(points: newPoints);
    } catch (e) {
      print('Error completing quest: $e');
    }
  }

  Future<List<int>> getCompletedQuestIds() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return [];

    try {
      final completedQuests = await _supabase
          .from('user_progress')
          .select('quest_id')
          .eq('user_id', user.id);

      return (completedQuests as List)
          .map((item) => item['quest_id'] as int)
          .toList();
    } catch (e) {
      print('Error getting completed quests: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getUserAchievements() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return [];

    try {
      final response = await _supabase
          .from('user_achievements')
          .select('achievement_id')
          .eq('user_id', user.id);

      return (response as List).map((item) {
        return {
          'id': item['achievement_id'] as int,
        };
      }).toList();
    } catch (e) {
      print('Error getting achievements: $e');
      return [];
    }
  }
}