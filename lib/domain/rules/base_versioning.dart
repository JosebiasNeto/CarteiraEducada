import '../../core/month/month_key.dart';
import '../models/models.dart';

/// Opções de "Aplicar a partir de" ao editar o mês base (D6): o mês atual (o
/// padrão), os seguintes e, com `earliest`, também os meses anteriores até ele.
/// A lista começa no mais antigo; o padrão continua sendo `today`.
List<MonthKey> applyFromOptions(
  MonthKey today, {
  int count = 12,
  MonthKey? earliest,
}) {
  final result = [today];
  while (result.length < count) {
    result.add(result.last.next);
  }
  if (earliest != null) {
    for (var m = today.previous; !m.isBefore(earliest); m = m.previous) {
      result.insert(0, m);
    }
  }
  return result;
}

/// Aplica uma nova versão de item recorrente a partir de `applyFrom`, sem
/// alterar meses anteriores.
List<RecurringVersion> applyRecurringVersion(
  List<RecurringVersion> existing,
  RecurringVersion incoming,
  MonthKey applyFrom,
) => _applyVersion<RecurringVersion>(
  existing: existing,
  incoming: incoming,
  applyFrom: applyFrom,
  validFromOf: (v) => v.validFrom,
  validToOf: (v) => v.validTo,
  withRange: (v, from, to) =>
      v.copyWith(validFrom: () => from, validTo: () => to),
);

/// Encerra um item recorrente a partir de `endFrom` (vigora até o mês anterior).
List<RecurringVersion> endRecurringFrom(
  List<RecurringVersion> existing,
  MonthKey endFrom,
) => _endFrom<RecurringVersion>(
  existing: existing,
  endFrom: endFrom,
  validFromOf: (v) => v.validFrom,
  validToOf: (v) => v.validTo,
  withValidTo: (v, to) => v.copyWith(validTo: () => to),
);

/// Aplica uma nova versão de item anual a partir de `applyFrom`.
List<AnnualVersion> applyAnnualVersion(
  List<AnnualVersion> existing,
  AnnualVersion incoming,
  MonthKey applyFrom,
) => _applyVersion<AnnualVersion>(
  existing: existing,
  incoming: incoming,
  applyFrom: applyFrom,
  validFromOf: (v) => v.validFrom,
  validToOf: (v) => v.validTo,
  withRange: (v, from, to) =>
      v.copyWith(validFrom: () => from, validTo: () => to),
);

/// Encerra um item anual a partir de `endFrom`.
List<AnnualVersion> endAnnualFrom(
  List<AnnualVersion> existing,
  MonthKey endFrom,
) => _endFrom<AnnualVersion>(
  existing: existing,
  endFrom: endFrom,
  validFromOf: (v) => v.validFrom,
  validToOf: (v) => v.validTo,
  withValidTo: (v, to) => v.copyWith(validTo: () => to),
);

/// Aplica uma nova versão de cartão a partir de `applyFrom`.
List<CardVersion> applyCardVersion(
  List<CardVersion> existing,
  CardVersion incoming,
  MonthKey applyFrom,
) => _applyVersion<CardVersion>(
  existing: existing,
  incoming: incoming,
  applyFrom: applyFrom,
  validFromOf: (v) => v.validFrom,
  validToOf: (v) => v.validTo,
  withRange: (v, from, to) =>
      v.copyWith(validFrom: () => from, validTo: () => to),
);

/// Encerra um cartão a partir de `endFrom`.
List<CardVersion> endCardFrom(
  List<CardVersion> existing,
  MonthKey endFrom,
) => _endFrom<CardVersion>(
  existing: existing,
  endFrom: endFrom,
  validFromOf: (v) => v.validFrom,
  validToOf: (v) => v.validTo,
  withValidTo: (v, to) => v.copyWith(validTo: () => to),
);

List<T> _applyVersion<T>({
  required List<T> existing,
  required T incoming,
  required MonthKey applyFrom,
  required MonthKey? Function(T) validFromOf,
  required MonthKey? Function(T) validToOf,
  required T Function(T, MonthKey? from, MonthKey? to) withRange,
}) {
  final result = <T>[];
  final prev = applyFrom.previous;
  for (final v in existing) {
    final from = validFromOf(v);
    final to = validToOf(v);
    // Versão que começa em ou após `applyFrom` é substituída pela nova edição.
    if (from != null && !from.isBefore(applyFrom)) continue;
    // Versão que já terminava antes de `applyFrom` fica intacta.
    if (to != null && to.isBefore(applyFrom)) {
      result.add(v);
      continue;
    }
    // Versão vigente antes de `applyFrom` é recortada no mês anterior.
    result.add(withRange(v, from, prev));
  }
  result.add(withRange(incoming, applyFrom, null));
  result.sort((a, b) => _compareStart(validFromOf(a), validFromOf(b)));
  return result;
}

List<T> _endFrom<T>({
  required List<T> existing,
  required MonthKey endFrom,
  required MonthKey? Function(T) validFromOf,
  required MonthKey? Function(T) validToOf,
  required T Function(T, MonthKey? to) withValidTo,
}) {
  final result = <T>[];
  final prev = endFrom.previous;
  for (final v in existing) {
    final from = validFromOf(v);
    final to = validToOf(v);
    if (from != null && !from.isBefore(endFrom)) continue;
    if (to != null && to.isBefore(endFrom)) {
      result.add(v);
      continue;
    }
    result.add(withValidTo(v, prev));
  }
  result.sort((a, b) => _compareStart(validFromOf(a), validFromOf(b)));
  return result;
}

int _compareStart(MonthKey? a, MonthKey? b) {
  if (a == null && b == null) return 0;
  if (a == null) return -1;
  if (b == null) return 1;
  return a.compareTo(b);
}
