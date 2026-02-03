// Если не нужны звуки - можно оставить пустым или удалить
class AudioService {
  // Заглушка для будущей реализации
  Future<void> playSound(String path) async {
    // Реализация с audioplayers если нужно
    print('Playing sound: $path');
  }

  void dispose() {
    // Очистка ресурсов
  }
}