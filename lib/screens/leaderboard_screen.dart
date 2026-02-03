import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../models/leaderboard_entry.dart';
import '../utils/color_palette.dart';
import '../common/animated_button.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  List<LeaderboardEntry> _leaderboard = [];
  LeaderboardEntry? _currentUserEntry;
  Map<String, dynamic> _stats = {};
  bool _isLoading = true;
  int _currentPage = 0;
  final int _pageSize = 20;

  @override
  void initState() {
    super.initState();
    _loadLeaderboard();
  }

  Future<void> _loadLeaderboard() async {
    setState(() => _isLoading = true);
    
    try {
      final leaderboard = await _supabaseService.getLeaderboard(
        limit: _pageSize,
        offset: _currentPage * _pageSize,
      );
      
      final userEntry = await _supabaseService.getUserLeaderboardEntry();
      final stats = await _supabaseService.getLeaderboardStats();
      
      setState(() {
        _leaderboard = leaderboard;
        _currentUserEntry = userEntry;
        _stats = stats;
      });
    } catch (e) {
      print('Error loading leaderboard: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildRankIcon(int rank) {
    switch (rank) {
      case 1:
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.amber.withOpacity(0.2),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.amber, width: 2),
          ),
          child: const Center(
            child: Text(
              '🥇',
              style: TextStyle(fontSize: 20),
            ),
          ),
        );
      case 2:
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.grey.withOpacity(0.2),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey, width: 2),
          ),
          child: const Center(
            child: Text(
              '🥈',
              style: TextStyle(fontSize: 20),
            ),
          ),
        );
      case 3:
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.brown.withOpacity(0.2),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.brown, width: 2),
          ),
          child: const Center(
            child: Text(
              '🥉',
              style: TextStyle(fontSize: 20),
            ),
          ),
        );
      default:
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '$rank',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),
        );
    }
  }

  Widget _buildStatsCard() {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const Text(
              'Статистика рейтинга',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  '${_stats['totalPlayers'] ?? 0}',
                  'Игроков',
                  Icons.people,
                  Colors.blue,
                ),
                _buildStatItem(
                  '${(_stats['averagePoints'] ?? 0).toStringAsFixed(0)}',
                  'Средний балл',
                  Icons.trending_up,
                  Colors.green,
                ),
                if (_currentUserEntry != null)
                  _buildStatItem(
                    '${_currentUserEntry!.rankPosition}',
                    'Ваша позиция',
                    Icons.person_pin,
                    AppColors.primary,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String value, String label, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 30, color: color),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 14, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildLeaderboardList() {
    if (_leaderboard.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.leaderboard_outlined, size: 80, color: Colors.grey),
            const SizedBox(height: 20),
            const Text(
              'Рейтинг пуст',
              style: TextStyle(fontSize: 20, color: Colors.grey),
            ),
            const SizedBox(height: 10),
            const Text(
              'Станьте первым в рейтинге!',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            AnimatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Вернуться'),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      itemCount: _leaderboard.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final entry = _leaderboard[index];
        final isCurrentUser = _currentUserEntry?.id == entry.id;
        
        return ListTile(
          leading: _buildRankIcon(entry.rankPosition),
          title: Text(
            entry.displayName,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: isCurrentUser ? AppColors.primary : null,
            ),
          ),
          subtitle: Text(
            '${entry.totalPoints} очков • ${entry.completedQuests} заданий',
            style: TextStyle(
              color: isCurrentUser ? AppColors.primary.withOpacity(0.7) : Colors.grey,
            ),
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                entry.rankDisplay,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.secondary,
                ),
              ),
              if (entry.percentageOfTotal > 0)
                Text(
                  '${entry.percentageOfTotal.toStringAsFixed(1)}%',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
            ],
          ),
          tileColor: isCurrentUser ? AppColors.primary.withOpacity(0.05) : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🏆 Рейтинг игроков'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _loadLeaderboard,
            tooltip: 'Обновить',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Статистика
                _buildStatsCard(),
                
                const SizedBox(height: 16),
                
                // Заголовок таблицы
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    children: [
                      SizedBox(width: 50, child: Text('Ранг', style: TextStyle(fontWeight: FontWeight.bold))),
                      Expanded(child: Text('Игрок', style: TextStyle(fontWeight: FontWeight.bold))),
                      SizedBox(width: 100, child: Text('Результат', style: TextStyle(fontWeight: FontWeight.bold))),
                    ],
                  ),
                ),
                
                const SizedBox(height: 8),
                
                // Список игроков
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _loadLeaderboard,
                    child: _buildLeaderboardList(),
                  ),
                ),
                
                // Пагинация
                if (_leaderboard.length >= _pageSize)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: _currentPage > 0
                              ? () {
                                  setState(() => _currentPage--);
                                  _loadLeaderboard();
                                }
                              : null,
                        ),
                        Text('Страница ${_currentPage + 1}'),
                        IconButton(
                          icon: const Icon(Icons.arrow_forward),
                          onPressed: () {
                            setState(() => _currentPage++);
                            _loadLeaderboard();
                          },
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}