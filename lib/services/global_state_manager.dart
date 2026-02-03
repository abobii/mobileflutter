// lib/services/global_state_manager.dart
import 'package:supabase_flutter/supabase_flutter.dart';

class GlobalStateManager {
  static final GlobalStateManager _instance = GlobalStateManager._internal();
  factory GlobalStateManager() => _instance;
  GlobalStateManager._internal();

  final SupabaseClient _supabase = Supabase.instance.client;
  
  // Ключ для проверки инициализации
  bool _isAppInitialized = false;
  
  // Сигнал о готовности приложения
  bool get isAppInitialized => _isAppInitialized;
  
  void markAppInitialized() {
    _isAppInitialized = true;
  }
  
  // Принудительная проверка сессии
  Future<User?> forceCheckSession() async {
    try {
      final session = _supabase.auth.currentSession;
      return session?.user;
    } catch (e) {
      print('❌ Force check session error: $e');
      return null;
    }
  }
  
  // Очистка состояния при hot reload
  void resetOnHotReload() {
    if (_isAppInitialized) {
      print('🔄 Hot reload detected, refreshing auth state...');
      // Перепроверяем сессию
      forceCheckSession();
    }
  }
}