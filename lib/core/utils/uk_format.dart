/// Допоміжні функції для українських дат і відмінків числівників.
abstract final class UkFormat {
  static const List<String> _weekdays = [
    'Понеділок',
    'Вівторок',
    'Середа',
    'Четвер',
    'Пʼятниця',
    'Субота',
    'Неділя',
  ];

  static const List<String> _monthsGenitive = [
    'січня',
    'лютого',
    'березня',
    'квітня',
    'травня',
    'червня',
    'липня',
    'серпня',
    'вересня',
    'жовтня',
    'листопада',
    'грудня',
  ];

  /// наприклад: «Понеділок, 28 вересня»
  static String weekdayDayMonth(DateTime date) =>
      '${_weekdays[date.weekday - 1]}, ${date.day} ${_monthsGenitive[date.month - 1]}';

  static const List<String> _months = [
    'Січень', 'Лютий', 'Березень', 'Квітень', 'Травень', 'Червень',
    'Липень', 'Серпень', 'Вересень', 'Жовтень', 'Листопад', 'Грудень',
  ];

  /// короткі дні тижня для календаря (з неділі, як на макеті)
  static const List<String> weekdaysShort = ['Нд', 'Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб'];

  /// наприклад: «Листопад 2026» (заголовок календаря)
  static String monthYear(DateTime date) =>
      '${_months[date.month - 1]} ${date.year}';

  /// наприклад: «12 листопада»
  static String dayMonth(DateTime date) =>
      '${date.day} ${_monthsGenitive[date.month - 1]}';

  /// наприклад: «07:30»
  static String time(DateTime date) =>
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  /// наприклад: «21 вересня 2026»
  static String dayMonthYear(DateTime date) =>
      '${date.day} ${_monthsGenitive[date.month - 1]} ${date.year}';

  /// наприклад: «12.05.2026» (поля дати у формах, як на макеті)
  static String numericDate(DateTime date) =>
      '${_two(date.day)}.${_two(date.month)}.${date.year}';

  /// наприклад: «01.05» (коротка дата в списку рослин)
  static String shortDate(DateTime date) => '${_two(date.day)}.${_two(date.month)}';

  /// наприклад: «09:00» з годин і хвилин
  static String hm(int hour, int minute) => '${_two(hour)}:${_two(minute)}';

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// назви місяців для випадного списку в календарі
  static List<String> get months => _months;

  /// обирає форму слова (1 робота/5 робіт і тд)
  static String plural(int n, String one, String few, String many) {
    final mod10 = n % 10;
    final mod100 = n % 100;
    if (mod10 == 1 && mod100 != 11) return one;
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) return few;
    return many;
  }

  /// спрощений кличний відмінок імені для привітання:
  /// Анна -> Анно, Марія -> Маріє, Таня -> Таню, Андрій -> Андрію, Іван -> Іване
  /// якщо правило не підходить (наприклад, латиниця), імʼя лишається як є
  static String vocative(String name) {
    if (name.length < 2) return name;
    final lower = name.toLowerCase();
    final stem = name.substring(0, name.length - 1);
    if (lower.endsWith('ія')) return '$stemє';
    if (lower.endsWith('а')) return '$stemо';
    if (lower.endsWith('я') || lower.endsWith('й')) return '$stemю';
    if (lower.endsWith('о')) return '$stemе';
    if (RegExp(r'[бвдзлмнпрстф]$').hasMatch(lower)) return '$nameе';
    return name;
  }
}
