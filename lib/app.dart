// lib/app.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'services/supabase_service.dart';
import 'services/global_state_manager.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final SupabaseService _supabaseService = SupabaseService();
  final SupabaseClient _supabase = Supabase.instance.client;
  
  User? _user;
  bool _isLoading = true;
  bool _forceChecked = false;

  @override
  void initState() {
    super.initState();
    print('🔄 App initState вызван');
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    print('🔍 Initializing app with force check...');
    
    try {
      // ПЕРВЫЙ СПОСОБ: текущий пользователь
      final currentUser = _supabase.auth.currentUser;
      print('👤 Current user (immediate): ${currentUser?.email}');
      
      // ВТОРОЙ СПОСОБ: принудительная проверка сессии
      if (!_forceChecked) {
        print('🔍 Force checking session...');
        try {
          // Получаем сессию из Supabase
          final session = _supabase.auth.currentSession;
          print('🔍 Session exists: ${session != null}');
          print('🔍 Session user: ${session?.user?.email}');
          
          // Обновляем пользователя
          setState(() {
            _user = session?.user ?? currentUser;
            _forceChecked = true;
          });
        } catch (e) {
          print('❌ Error in force check: $e');
        }
      }
      
      // ТРЕТИЙ СПОСОБ: слушатель изменений
      _setupAuthListener();
      
    } catch (e) {
      print('❌ Error in app initialization: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
      
      // Отмечаем инициализацию в глобальном менеджере
      final globalStateManager = Provider.of<GlobalStateManager>(context, listen: false);
      globalStateManager.markAppInitialized();
    }
  }

  void _setupAuthListener() {
    print('🎧 Setting up auth listener...');
    
    _supabase.auth.onAuthStateChange.listen((data) {
      final event = data.event;
      final session = data.session;
      final user = session?.user;
      
      print('📡 Auth state changed: $event');
      print('📡 Session: ${session != null ? "exists" : "null"}');
      print('📡 User: ${user?.email}');
      print('📡 Current route: ${Navigator.of(context).canPop()}');
      
      setState(() {
        if (event == AuthChangeEvent.signedIn || 
            event == AuthChangeEvent.initialSession || 
            event == AuthChangeEvent.tokenRefreshed) {
          _user = user;
        } else if (event == AuthChangeEvent.signedOut || 
                   event == AuthChangeEvent.userDeleted) {
          _user = null;
        }
        _isLoading = false;
      });
      
      // Дополнительная логика при входе
      if (event == AuthChangeEvent.signedIn && user != null) {
        print('🎉 User signed in: ${user.email}');
        _onUserSignedIn();
      }
    });
  }
  
  void _onUserSignedIn() {
    // Можно добавить дополнительные действия при входе
    print('🏠 User is signed in, app should show HomeScreen');
  }

  @override
  Widget build(BuildContext context) {
    print('🏗️ Building App widget');
    print('   - isLoading: $_isLoading');
    print('   - user: ${_user?.email}');
    print('   - forceChecked: $_forceChecked');
    
    if (_isLoading) {
      return _buildLoadingScreen();
    }
    
    // Если пользователь не авторизован - показываем AuthScreen
    if (_user == null) {
      print('👤 No user, showing AuthScreen');
      return const AuthScreen();
    }
    
    // Если пользователь авторизован - показываем HomeScreen
    print('👤 User found, showing HomeScreen');
    return const HomeScreen();
  }

  Widget _buildLoadingScreen() {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 20),
            Text(
              'Инициализация приложения...',
              style: TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
  
  @override
  void reassemble() {
    // Вызывается при hot reload
    super.reassemble();
    print('🔥 Hot reload detected in App widget');
    
    // Принудительно проверяем сессию
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        print('🔄 Re-checking auth state after hot reload');
        _checkAuthState();
      }
    });
  }
  
  Future<void> _checkAuthState() async {
    try {
      final user = _supabase.auth.currentUser;
      print('🔍 Re-check: Current user = ${user?.email}');
      
      if (user != null && _user == null) {
        print('🔄 User found after hot reload, updating state');
        setState(() {
          _user = user;
        });
      }
    } catch (e) {
      print('❌ Error in re-check: $e');
    }
  }
}