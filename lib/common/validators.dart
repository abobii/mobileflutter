class Validators {
  // Из первого приложения
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email обязателен';
    }
    
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Введите корректный email';
    }
    
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Пароль обязателен';
    }
    
    if (value.length < 6) {
      return 'Пароль должен содержать минимум 6 символов';
    }
    
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Подтвердите пароль';
    }
    
    if (value != password) {
      return 'Пароли не совпадают';
    }
    
    return null;
  }

  static String? validateFullName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Имя обязательно';
    }
    
    if (value.trim().length < 2) {
      return 'Имя должно содержать минимум 2 символа';
    }
    
    return null;
  }

  // Из второго приложения
  static String? validateMass(String? value) {
    if (value == null || value.isEmpty) {
      return 'Введите массу';
    }
    
    final mass = double.tryParse(value);
    if (mass == null) {
      return 'Введите корректное число';
    }
    
    if (mass < 0) {
      return 'Масса не может быть отрицательной';
    }
    
    if (mass > 1000) {
      return 'Масса слишком большая';
    }
    
    return null;
  }

  static String? validateFormula(String? value) {
    if (value == null || value.isEmpty) {
      return 'Введите формулу';
    }
    
    if (!RegExp(r'^[A-Za-z0-9]+$').hasMatch(value)) {
      return 'Формула содержит недопустимые символы';
    }
    
    return null;
  }

  static String? validateCoefficient(String? value) {
    if (value == null || value.isEmpty) {
      return 'Введите коэффициент';
    }
    
    final coefficient = int.tryParse(value);
    if (coefficient == null || coefficient <= 0) {
      return 'Коэффициент должен быть положительным числом';
    }
    
    return null;
  }
}