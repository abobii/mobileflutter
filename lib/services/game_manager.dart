import '../models/quest.dart';
import '../models/substance.dart';
import '../models/chemical_reaction.dart';
import 'supabase_service.dart';

class GameManager {
  int _playerPoints = 0;
  final List<int> _completedQuests = [];
  final List<Quest> _allQuests = [];
  final List<Substance> _allSubstances = [];
  final List<ChemicalReaction> _allReactions = [];
  
  final SupabaseService _supabaseService = SupabaseService();
  
  bool _isInitialized = false;
  bool _isInitializing = false;

  int get playerPoints => _playerPoints;
  List<int> get completedQuests => List.from(_completedQuests);
  List<Quest> get availableQuests => _allQuests.where((q) => !_completedQuests.contains(q.questId)).toList();
  List<Quest> get allQuests => List.from(_allQuests);
  bool get isInitialized => _isInitialized;

  Future<void> initializeGameData() async {
    if (_isInitialized || _isInitializing) {
      return;
    }
    
    _isInitializing = true;
    print('🔄 GameManager initializing...');
    
    try {
      _allQuests.clear();
      _allSubstances.clear();
      _allReactions.clear();
      _completedQuests.clear();
      _playerPoints = 0;
      
      final substances = await _supabaseService.getAllSubstances();
      final quests = await _supabaseService.getAllQuests();
      final reactions = await _supabaseService.getAllReactions();
      final progress = await _supabaseService.getUserProgress();
      
      _allSubstances.addAll(substances);
      _allQuests.addAll(quests);
      _allReactions.addAll(reactions);
      
      _playerPoints = progress['points'] ?? 0;
      
      // Проверяем, что progress['completedQuests'] это List
      if (progress['completedQuests'] != null) {
        if (progress['completedQuests'] is List<int>) {
          _completedQuests.addAll(progress['completedQuests'] as List<int>);
        } else if (progress['completedQuests'] is List<dynamic>) {
          _completedQuests.addAll((progress['completedQuests'] as List<dynamic>)
              .whereType<int>()
              .toList()
              .cast<int>());
        }
      }
      
      // Синхронизируем старые достижения
      await syncExistingAchievements();
      
      // Инициализируем рекорд пользователя после загрузки данных
      await initializeUserLeaderboard();
      
      print('✅ GameManager initialized:');
      print('   - Substances: ${_allSubstances.length}');
      print('   - Quests: ${_allQuests.length}');
      print('   - Reactions: ${_allReactions.length}');
      print('   - Points: $_playerPoints');
      print('   - Completed quests: ${_completedQuests.length}');
      print('   - Available quests: ${availableQuests.length}');
      
    } catch (e) {
      print('❌ Error initializing GameManager: $e');
      _playerPoints = 0;
      _completedQuests.clear();
    } finally {
      _isInitialized = true;
      _isInitializing = false;
    }
  }

  Future<void> syncExistingAchievements() async {
    try {
      print('🔄 Syncing existing completed quests to achievements...');
      
      final user = await _supabaseService.getCurrentUser();
      if (user == null) return;
      
      // Для каждого выполненного задания "эмулируем" вставку в user_progress
      // чтобы сработал триггер check_achievements_on_quest_complete
      for (final questId in _completedQuests) {
        try {
          await _supabaseService.completeQuest(
            questId: questId,
            points: 0, // Очки уже начислены
            usedMasses: null,
            efficiency: null,
          );
        } catch (e) {
          print('⚠️ Error syncing quest $questId: $e');
        }
      }
      
      print('✅ Existing achievements sync complete');
    } catch (e) {
      print('❌ Error syncing achievements: $e');
    }
  }

  Future<void> initializeUserLeaderboard() async {
    try {
      final user = await _supabaseService.getCurrentUser();
      if (user == null) {
        print('⚠️ No user found, skipping leaderboard initialization');
        return;
      }
      
      await _supabaseService.updateLeaderboard(
        points: _playerPoints,
        completedQuests: _completedQuests.length,
      );
      print('✅ User leaderboard initialized');
    } catch (e) {
      print('❌ Error initializing user leaderboard: $e');
      // Не блокируем приложение из-за ошибки рейтинга
    }
  }

  void completeQuest(int questId) {
    try {
      if (!_completedQuests.contains(questId)) {
        final quest = _allQuests.firstWhere((q) => q.questId == questId);
        _completedQuests.add(questId);
        _playerPoints += quest.rewardPoints;
        
        print('🎯 Updating quest $questId: +${quest.rewardPoints} points');
        
        // Обновляем в Supabase (задание)
        _supabaseService.completeQuest(
          questId: questId,
          points: quest.rewardPoints,
        );
        
        // Обновляем рейтинг с принудительным пересчетом
        _updateLeaderboardWithDelay();
        
        print('🎉 Quest $questId completed! Total points: $_playerPoints');
        print('   - Available quests now: ${availableQuests.length}');
      }
    } catch (e) {
      print('❌ Error completing quest $questId: $e');
    }
  }

  Future<void> _updateLeaderboardWithDelay() async {
    try {
      // Сначала обновляем рейтинг
      await _supabaseService.updateLeaderboard(
        points: _playerPoints,
        completedQuests: _completedQuests.length,
      );
      
      print('✅ Leaderboard updated, waiting for DB sync...');
      
      // Ждем немного, чтобы база данных успела обработать триггер
      await Future.delayed(const Duration(milliseconds: 500));
      
      // Запрашиваем обновленный рейтинг
      final user = await _supabaseService.getCurrentUser();
      if (user != null) {
        // Даем еще немного времени
        await Future.delayed(const Duration(milliseconds: 300));
        
        final rank = await _supabaseService.getUserRank(user.id);
        print('📊 Updated rank after quest: $rank');
      }
    } catch (e) {
      print('❌ Error in delayed leaderboard update: $e');
    }
  }

  Future<void> resetProgress() async {
    print('🔄 Resetting progress...');
    
    _playerPoints = 0;
    _completedQuests.clear();
    
    // Здесь нужно добавить метод сброса в SupabaseService
    print('✅ Progress reset complete');
  }

  Substance? getSubstanceById(int id) {
    try {
      return _allSubstances.firstWhere((s) => s.substanceId == id);
    } catch (e) {
      print('⚠️ Substance with id $id not found');
      return null;
    }
  }

  Quest? getQuestById(int id) {
    try {
      return _allQuests.firstWhere((q) => q.questId == id);
    } catch (e) {
      print('⚠️ Quest with id $id not found');
      return null;
    }
  }

  ChemicalReaction? getReactionById(int id) {
    try {
      return _allReactions.firstWhere((r) => r.reactionId == id);
    } catch (e) {
      print('⚠️ Reaction with id $id not found');
      return null;
    }
  }

  bool isQuestCompleted(int questId) {
    return _completedQuests.contains(questId);
  }

  double getProgressPercentage() {
    if (_allQuests.isEmpty) return 0.0;
    return (_completedQuests.length / _allQuests.length) * 100;
  }

  void printDebugInfo() {
    print('\n=== 🧪 GAME MANAGER DEBUG INFO ===');
    print('Initialized: $_isInitialized');
    print('Player Points: $_playerPoints');
    print('Completed Quests: ${_completedQuests.length}');
    print('All Quests: ${_allQuests.length}');
    print('Available Quests: ${availableQuests.length}');
    print('Quest IDs: ${_allQuests.map((q) => q.questId).toList()}');
    print('Completed IDs: $_completedQuests');
    print('Progress: ${getProgressPercentage().toStringAsFixed(1)}%');
    print('================================\n');
  }
  
  // Дополнительные геттеры для отладки
  List<Substance> get allSubstances => List.from(_allSubstances);
  List<ChemicalReaction> get allReactions => List.from(_allReactions);
}