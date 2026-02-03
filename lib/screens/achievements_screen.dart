// lib/screens/achievements_screen.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _achievements = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    print('🔥 НОВЫЙ КОД ДОСТИЖЕНИЙ ЗАПУЩЕН!');
    _loadData();
  }

  Future<void> _loadData() async {
    print('🔄 Загрузка данных...');
    
    setState(() => _isLoading = true);

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        print('❌ Нет пользователя');
        return;
      }

      print('👤 Пользователь: ${user.email}');
      
      // 1. Все достижения
      final allAchievementsResult = await _supabase
          .from('achievements')
          .select('*')
          .order('id');
      
      final allAchievements = (allAchievementsResult as List)
          .cast<Map<String, dynamic>>();
      
      print('📊 Всего: ${allAchievements.length}');

      // 2. Разблокированные
      final unlockedResult = await _supabase
          .from('user_achievements')
          .select('achievement_id')
          .eq('user_id', user.id);
      
      List<int> unlockedIds = [];
      
      if (unlockedResult != null && unlockedResult is List) {
        for (var item in (unlockedResult as List)) {
          if (item is Map<String, dynamic>) {
            final id = item['achievement_id'];
            if (id is int) unlockedIds.add(id);
          }
        }
      }
      
      print('🔓 Разблокировано ID: $unlockedIds');
      print('📈 Статистика: ${unlockedIds.length}/${allAchievements.length}');

      // 3. Финальный список
      final List<Map<String, dynamic>> finalList = [];
      
      for (var achievement in allAchievements) {
        final id = achievement['id'] as int;
        final isUnlocked = unlockedIds.contains(id);
        
        print('   ▶️ ID $id: ${isUnlocked ? "РАЗБЛОКИРОВАНО" : "ЗАБЛОКИРОВАНО"}');

        finalList.add({
          'id': id,
          'title': achievement['title'],
          'description': achievement['description'],
          'reward_points': achievement['reward_points'],
          'is_unlocked': isUnlocked,
        });
      }

      setState(() {
        _achievements = finalList;
        _isLoading = false;
      });
      
      print('✅ Загрузка завершена!');

    } catch (e) {
      print('❌ Ошибка: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unlockedCount = _achievements.where((a) => a['is_unlocked'] == true).length;
    final totalCount = _achievements.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Достижения'),
        backgroundColor: Colors.blue,
      ),
      body: Column(
        children: [
          // Прогресс
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.blue[50],
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Прогресс:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  '$unlockedCount/$totalCount',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),
          ),
          
          // Список
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _achievements.length,
                    itemBuilder: (context, index) {
                      final achievement = _achievements[index];
                      final isUnlocked = achievement['is_unlocked'] == true;
                      final title = achievement['title'] as String? ?? '';
                      final points = achievement['reward_points'] as int? ?? 0;
                      
                      print('🎨 Элемент $index: ${isUnlocked ? "РАЗБЛОКИРОВАН" : "ЗАБЛОКИРОВАН"}');

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isUnlocked ? Colors.white : Colors.grey.shade200, // ИСПРАВЛЕНО
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isUnlocked ? Colors.green : Colors.grey, // ИСПРАВЛЕНО
                          ),
                        ),
                        child: Row(
                          children: [
                            // Иконка
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: isUnlocked ? Colors.green : Colors.grey.shade600, // ИСПРАВЛЕНО
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isUnlocked ? Icons.check : Icons.lock,
                                color: Colors.white,
                              ),
                            ),
                            
                            const SizedBox(width: 16),
                            
                            // Текст
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: isUnlocked ? Colors.black : Colors.grey.shade800, // ИСПРАВЛЕНО
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.star,
                                        size: 16,
                                        color: isUnlocked ? Colors.amber : Colors.grey.shade600, // ИСПРАВЛЕНО
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '$points очков',
                                        style: TextStyle(
                                          color: isUnlocked ? Colors.amber.shade700 : Colors.grey.shade700, // ИСПРАВЛЕНО
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            
                            // Статус
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: isUnlocked ? Colors.green.shade100 : Colors.grey.shade300, // ИСПРАВЛЕНО
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                isUnlocked ? 'Открыто' : 'Заблокировано',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isUnlocked ? Colors.green.shade800 : Colors.grey.shade700, // ИСПРАВЛЕНО
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}