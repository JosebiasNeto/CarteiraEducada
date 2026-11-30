/// Um mês-calendário identificado por `ano * 100 + mês` (ex.: `202612`).
class MonthKey implements Comparable<MonthKey> {
  const MonthKey(this.year, this.month)
    : assert(month >= 1 && month <= 12, 'mês entre 1 e 12');

  factory MonthKey.fromInt(int value) => MonthKey(value ~/ 100, value % 100);

  factory MonthKey.fromDate(DateTime date) => MonthKey(date.year, date.month);

  factory MonthKey.current() => MonthKey.fromDate(DateTime.now());

  final int year;
  final int month;

  int get value => year * 100 + month;

  MonthKey get next =>
      month == 12 ? MonthKey(year + 1, 1) : MonthKey(year, month + 1);

  MonthKey get previous =>
      month == 1 ? MonthKey(year - 1, 12) : MonthKey(year, month - 1);

  int get daysInMonth => DateTime(year, month + 1, 0).day;

  /// Dias 29, 30 e 31 viram o último dia em meses mais curtos.
  int clampDay(int day) =>
      day < 1 ? 1 : (day > daysInMonth ? daysInMonth : day);

  bool isBefore(MonthKey other) => value < other.value;
  bool isAfter(MonthKey other) => value > other.value;

  /// Meses de `this` até `end`, inclusive. Vazio se `end` for anterior.
  List<MonthKey> rangeTo(MonthKey end) {
    final result = <MonthKey>[];
    var cursor = this;
    while (!cursor.isAfter(end)) {
      result.add(cursor);
      cursor = cursor.next;
    }
    return result;
  }

  static const monthNames = [
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ];

  /// `dezembro de 2026`
  String get label => '${monthNames[month - 1]} de $year';

  /// `05/12`
  String dayLabel(int day) =>
      '${clampDay(day).toString().padLeft(2, '0')}/${month.toString().padLeft(2, '0')}';

  @override
  int compareTo(MonthKey other) => value.compareTo(other.value);

  @override
  bool operator ==(Object other) => other is MonthKey && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => '$value';
}
