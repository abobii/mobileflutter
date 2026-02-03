import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/game_manager.dart';
import '../services/supabase_service.dart';
import '../services/theme_manager.dart';
import 'quest_selection_screen.dart';
import 'progress_screen.dart';
import 'achievements_screen.dart';
import 'settings_screen.dart';
import 'leaderboard_screen.dart';
import '../models/lab_assistant.dart';
import '../common/lab_assistant_widget.dart';
import '../utils/color_palette.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GameManager _gameManager = GameManager();
  final SupabaseService _supabaseService = SupabaseService();
  final LabAssistant _assistant = LabAssistant(
    name: 'Дмитрий',
    imagePath: 'assets/images/lab_assistant.png',
    phrases: [
      'Добро пожаловать в химическую лабораторию!',
      'Готовы провести несколько экспериментов?',
      'Не забудьте надеть защитные очки!',
      'Химия - это весело и интересно!',
      'Сегодня отличный день для экспериментов!',
      'Помните о технике безопасности!',
    ],
  );

  bool _isLoading = true;
  String _loadingStatus = 'Загружаем лабораторию...';
  String _userName = 'Пользователь';
  int _userPoints = 0;
  int _userRank = 0;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializeGame();
  }

  Future<void> _initializeGame() async {
    if (!mounted) return;
    
    try {
      if (!mounted) return;
      setState(() {
        _loadingStatus = 'Загружаем ваш профиль...';
        _errorMessage = null;
      });
      
      final profile = await _supabaseService.getUserProfile();
      if (!mounted) return;
      
      if (profile != null) {
        if (!mounted) return;
        setState(() {
          _userName = profile.fullName ?? profile.email.split('@')[0];
          _userPoints = profile.points;
        });
        
        final user = await _supabaseService.getCurrentUser();
        if (user != null && mounted) {
          await Future.delayed(const Duration(milliseconds: 1000));
          
          try {
            final rank = await _supabaseService.getUserRank(user.id);
            if (mounted) {
              setState(() {
                _userRank = rank;
              });
            }
          } catch (e) {
            // Игнорируем ошибку получения рейтинга
          }
        }
      }
      
      if (!mounted) return;
      setState(() {
        _loadingStatus = 'Загружаем вещества и квесты...';
      });
      
      await _gameManager.initializeGameData();
      
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _loadingStatus = 'Ошибка загрузки';
        });
        
        _showErrorDialog(e.toString());
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showErrorDialog(String error) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ошибка загрузки'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Не удалось загрузить данные игры.'),
            const SizedBox(height: 10),
            SelectableText(
              'Ошибка: ${error.length > 100 ? '${error.substring(0, 100)}...' : error}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Понятно'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _retryInitialization();
            },
            child: const Text('Повторить'),
          ),
        ],
      ),
    );
  }

  void _retryInitialization() {
    setState(() {
      _isLoading = true;
      _loadingStatus = 'Повторная загрузка...';
      _errorMessage = null;
    });
    _initializeGame();
  }

  void _navigateToQuestSelection() {
    if (!_gameManager.isInitialized) {
      _showNotInitializedDialog();
      return;
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => QuestSelectionScreen(
          gameManager: _gameManager,
          onQuestCompleted: _onQuestCompleted,
        ),
      ),
    );
  }

  void _onQuestCompleted() {
    setState(() {
      _userPoints = _gameManager.playerPoints;
      _updateUserRankWithRetry();
    });
  }

  Future<void> _updateUserRankWithRetry() async {
    try {
      final user = await _supabaseService.getCurrentUser();
      if (user != null) {
        await Future.delayed(const Duration(milliseconds: 800));
        
        int? rank;
        int attempts = 0;
        
        while (rank == null && attempts < 3) {
          try {
            rank = await _supabaseService.getUserRank(user.id);
            if (rank != null && rank > 0) {
              break;
            }
          } catch (e) {
            // Игнорируем ошибку
          }
          
          attempts++;
          if (rank == null && attempts < 3) {
            await Future.delayed(const Duration(milliseconds: 500));
          }
        }
        
        if (rank != null && rank > 0) {
          setState(() {
            _userRank = rank!;
          });
        }
      }
    } catch (e) {
      // Игнорируем ошибку обновления рейтинга
    }
  }

  void _navigateToProgress() {
    if (!_gameManager.isInitialized) {
      _showNotInitializedDialog();
      return;
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProgressScreen(gameManager: _gameManager),
      ),
    );
  }

 void _navigateToAchievements() {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => const AchievementsScreen(),
    ),
  );
}

  void _navigateToLeaderboard() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const LeaderboardScreen(),
      ),
    );
  }

  void _navigateToSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SettingsScreen()),
    );
  }

  void _showNotInitializedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Данные не загружены'),
        content: const Text('Пожалуйста, подождите завершения загрузки игровых данных.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _signOut() async {
    try {
      await _supabaseService.signOut();
    } catch (e) {
      // Игнорируем ошибку выхода
    }
  }

  Color _getRankColor(int rank) {
    if (rank == 1) return Colors.amber;
    if (rank == 2) return Colors.grey;
    if (rank == 3) return Colors.brown;
    return AppColors.primary;
  }

  @override
  Widget build(BuildContext context) {
    final themeManager = Provider.of<ThemeManager>(context);
    
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.background,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              Text(
                _loadingStatus,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Ошибка загрузки',
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('🧪 Химический симулятор'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            onPressed: () {
              _updateUserRankWithRetry();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Обновляем рейтинг...'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
            tooltip: 'Обновить рейтинг',
          ),
          
          IconButton(
            icon: const Icon(Icons.leaderboard_outlined, size: 24),
            onPressed: _navigateToLeaderboard,
            tooltip: 'Таблица лидеров',
          ),
          
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            margin: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.emoji_events, size: 16),
                const SizedBox(width: 4),
                Text(
                  '$_userPoints',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_userRank > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: _getRankColor(_userRank),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '$_userRank',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _signOut,
            tooltip: 'Выйти',
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // Приветствие с рейтингом
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.person, size: 30, color: AppColors.primary),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Привет, $_userName!',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.emoji_events, size: 16, color: Colors.amber),
                                const SizedBox(width: 4),
                                Text(
                                  '$_userPoints очков',
                                  style: const TextStyle(color: Colors.grey),
                                ),
                                if (_userRank > 0) ...[
                                  const SizedBox(width: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: _getRankColor(_userRank).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: _getRankColor(_userRank),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _userRank <= 3 ? Icons.emoji_events : Icons.leaderboard,
                                          size: 12,
                                          color: _getRankColor(_userRank),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Ранг #$_userRank',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: _getRankColor(_userRank),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.leaderboard_outlined, size: 24),
                        onPressed: _navigateToLeaderboard,
                        tooltip: 'Перейти к рейтингу',
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Лаборант
              LabAssistantWidget(assistant: _assistant),
              
              const SizedBox(height: 16),
              
              // Основные кнопки
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.0,
                  children: [
                    _buildMenuCard(
                      icon: Icons.science,
                      title: 'Эксперименты',
                      subtitle: _gameManager.isInitialized 
                          ? '${_gameManager.availableQuests.length} доступно'
                          : 'Загрузка...',
                      color: Colors.blue,
                      onTap: _navigateToQuestSelection,
                    ),
                    _buildMenuCard(
                      icon: Icons.leaderboard,
                      title: 'Прогресс',
                      subtitle: 'Ваши результаты',
                      color: Colors.green,
                      onTap: _navigateToProgress,
                    ),
                    _buildMenuCard(
                      icon: Icons.emoji_events,
                      title: 'Достижения',
                      subtitle: 'Ваши награды',
                      color: Colors.amber,
                      onTap: _navigateToAchievements,
                    ),
                    _buildMenuCard(
                      icon: Icons.settings,
                      title: 'Настройки',
                      subtitle: 'Тема, звук',
                      color: Colors.grey,
                      onTap: _navigateToSettings,
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 8),
              
              // Информация о версии
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Химическая лаборатория v2.0',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    Switch(
                      value: themeManager.isDark,
                      onChanged: (value) {
                        themeManager.toggleTheme(value);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 3,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}