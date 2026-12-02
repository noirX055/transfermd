// Лабораторная работа № 1 — Часть B: Упражнения на языке Dart (E1–E6)
// Студент: Vozian Artiom, группа TI-235
// Дисциплина: Программирование мобильных приложений (PAM)

// E1. Переменные и null safety
// Преобразует строку (возможно null) в целое число, возвращая fallback при неудаче.
// Используются только int.tryParse и оператор ?? (без оператора !).
int parseOrDefault(String? input, int fallback) {
  return int.tryParse(input ?? '') ?? fallback;
}

// E2. Коллекции и функциональные методы
// Среднее проходных оценок (>= 5) исключительно через where/reduce и свойства списка,
// без циклов for/while. Если оценок >= 5 нет, возвращает 0.0.
double promotedAverage(List<int> grades) {
  final passed = grades.where((grade) => grade >= 5).toList();
  if (passed.isEmpty) return 0.0;
  final sum = passed.reduce((acc, grade) => acc + grade);
  return sum / passed.length;
}

// E3. Функции с именованными и необязательными параметрами
// Форматирование цены с валютой по умолчанию 'MDL' и точностью decimals = 2.
String formatPrice(double amount, {String currency = 'MDL', int decimals = 2}) {
  return '${amount.toStringAsFixed(decimals)} $currency';
}

// E4. Классы
class Student {
  final String name;
  final String group;

  const Student(this.name, this.group);

  const Student.guest()
      : name = 'Guest',
        group = '—';

  @override
  String toString() => 'Student($name, $group)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Student &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          group == other.group;

  @override
  int get hashCode => Object.hash(name, group);
}

// E5. Mixin
mixin Loggable {
  void log(String msg) {
    print('[$runtimeType] $msg');
  }
}

class CartService with Loggable {
  void addItem(String item) {
    log('товар добавлен: $item');
  }
}

class AuthService with Loggable {
  void login(String username) {
    log('пользователь вошёл: $username');
  }
}

// E6. Асинхронное программирование
Future<String> fetchProfile(String username) async {
  await Future.delayed(const Duration(seconds: 2));
  return 'Профиль: $username, группа TI-235, решено упражнений: 42';
}

Future<void> main() async {
  print('=== E1. Переменные и null safety ===');
  print("parseOrDefault('42', 0)    -> ${parseOrDefault('42', 0)}");
  print("parseOrDefault('abc', 0)   -> ${parseOrDefault('abc', 0)}");
  print("parseOrDefault(null, 7)    -> ${parseOrDefault(null, 7)}");
  print("parseOrDefault('7.5', -1)  -> ${parseOrDefault('7.5', -1)}");

  print('\n=== E2. Коллекции и функциональные методы ===');
  print(
    'promotedAverage([9, 4, 7, 10, 3, 5]) -> ${promotedAverage([9, 4, 7, 10, 3, 5])}',
  );
  print('promotedAverage([10, 10, 9])         -> ${promotedAverage([10, 10, 9])}');
  print('promotedAverage([3, 4, 2])           -> ${promotedAverage([3, 4, 2])}');

  print('\n=== E3. Функции с именованными и необязательными параметрами ===');
  print('formatPrice(12.5)                             -> "${formatPrice(12.5)}"');
  print(
    'formatPrice(12.5, currency: \'MDL\')            -> "${formatPrice(12.5, currency: 'MDL')}"',
  );
  print(
    'formatPrice(99.999, currency: \'EUR\')          -> "${formatPrice(99.999, currency: 'EUR')}"',
  );
  print(
    'formatPrice(7.5, currency: \'USD\', decimals: 1) -> "${formatPrice(7.5, currency: 'USD', decimals: 1)}"',
  );

  print('\n=== E4. Классы ===');
  print(Student('Vozian Artiom', 'TI-235'));
  print(Student('Ana Rusu', 'TI-231'));
  print(const Student.guest());
  print(
    "Student('Ana Rusu', 'TI-231') == Student('Ana Rusu', 'TI-231') -> "
    "${Student('Ana Rusu', 'TI-231') == Student('Ana Rusu', 'TI-231')}",
  );
  print(
    "{Student('Ana Rusu', 'TI-231'), Student('Ana Rusu', 'TI-231')}.length -> "
    "${{Student('Ana Rusu', 'TI-231'), Student('Ana Rusu', 'TI-231')}.length}",
  );

  print('\n=== E5. Mixin ===');
  CartService().addItem('Paracetamol');
  AuthService().login('artiom.vozian');

  print('\n=== E6. Асинхронное программирование ===');
  const user = 'artiom.vozian';
  print('Загружается профиль пользователя $user...');
  final profile = await fetchProfile(user);
  print(profile);
  print('Готово.');
}
