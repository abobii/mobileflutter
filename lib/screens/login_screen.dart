import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'forgot_password_screen.dart';
import 'home_screen.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  final AuthService _authService = AuthService();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заполните все поля')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      print('🔐 Attempting sign in with: ${_emailController.text}');
      
      final response = await _authService.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (response.user != null) {
        print('✅ Успешный вход: ${response.user!.email}');
        print('✅ Session: ${response.session != null ? "created" : "not created"}');
        
        // Даем время Supabase обновиться
        await Future.delayed(const Duration(milliseconds: 300));
        
        // Проверяем текущего пользователя
        final currentUser = Supabase.instance.client.auth.currentUser;
        print('✅ Double-check user: ${currentUser?.email}');
        
        if (currentUser != null) {
          // Показать успешное сообщение
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Вход выполнен успешно!'),
              backgroundColor: Colors.green,
              duration: Duration(milliseconds: 800),
            ),
          );
          
          // Ждем немного для UX
          await Future.delayed(const Duration(milliseconds: 500));
          
          // ГАРАНТИРОВАННАЯ навигация на HomeScreen
          if (mounted) {
            _navigateToHomeWithGuarantee();
          }
        } else {
          throw Exception('User session not persisted');
        }
      }
    } on AuthException catch (e) {
      String errorMessage = 'Ошибка входа';
      
      if (e.message.contains('Invalid login credentials')) {
        errorMessage = 'Неверный email или пароль';
      } else if (e.message.contains('Email not confirmed')) {
        errorMessage = 'Email не подтвержден';
      } else if (e.message.contains('Too many requests')) {
        errorMessage = 'Слишком много попыток. Попробуйте позже';
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      print('❌ Critical sign in error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Системная ошибка: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _navigateToHomeWithGuarantee() {
    print('🔄 Starting navigation to HomeScreen');
    
    // Попытка 1: Немедленная навигация
    try {
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => const HomeScreen(),
        ),
        (route) => false,
      );
      print('✅ Navigation successful (attempt 1)');
      return;
    } catch (e) {
      print('⚠️ Navigation attempt 1 failed: $e');
    }
    
    // Попытка 2: Через postFrameCallback
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      
      try {
        Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => const HomeScreen(),
          ),
          (route) => false,
        );
        print('✅ Navigation successful (attempt 2)');
      } catch (e) {
        print('⚠️ Navigation attempt 2 failed: $e');
        
        // Попытка 3: С задержкой
        Future.delayed(const Duration(milliseconds: 300), () {
          if (!mounted) return;
          
          try {
            Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => const HomeScreen(),
              ),
              (route) => false,
            );
            print('✅ Navigation successful (attempt 3)');
          } catch (e) {
            print('❌ All navigation attempts failed: $e');
            _showNavigationErrorDialog();
          }
        });
      }
    });
  }

  void _showNavigationErrorDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ошибка навигации'),
        content: const Text('Не удалось перейти на главный экран. Попробуйте перезапустить приложение.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // Попробуем еще раз
              _navigateToHomeWithGuarantee();
            },
            child: const Text('Повторить'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Вход'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              
              const Text(
                'Войдите в аккаунт',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              
              Text(
                'Введите ваш email и пароль',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 40),
              
              // Поле email
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email),
                  hintText: 'example@mail.com',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 20),
              
              // Поле пароля
              TextField(
                controller: _passwordController,
                decoration: InputDecoration(
                  labelText: 'Пароль',
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    onPressed: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                  ),
                  border: const OutlineInputBorder(),
                ),
                obscureText: _obscurePassword,
              ),
              const SizedBox(height: 10),
              
              // Забыли пароль?
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ForgotPasswordScreen(),
                      ),
                    );
                  },
                  child: const Text('Забыли пароль?'),
                ),
              ),
              const SizedBox(height: 30),
              
              // Кнопка входа
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _signIn,
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Войти',
                          style: TextStyle(fontSize: 16),
                        ),
                ),
              ),
              const SizedBox(height: 20),
              
              // Ссылка на регистрацию
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Нет аккаунта?',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(width: 5),
                  TextButton(
                    onPressed: () {
                      // Здесь будет переход на экран регистрации
                    },
                    child: const Text(
                      'Зарегистрироваться',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}