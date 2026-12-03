import '../models/models.dart';

/// Estado exibido de um lançamento. Só `status` e os valores são gravados;
/// "alterado" e "ajustado" vêm da comparação com o valor do mês base.
enum EntryDisplayState { planned, changed, confirmed, adjusted, skipped }

EntryDisplayState displayStateOf(MonthEntry entry) {
  final differs = entry.forecastCents != entry.baseCents;
  switch (entry.status) {
    case EntryStatus.skipped:
      return EntryDisplayState.skipped;
    case EntryStatus.done:
      return differs ? EntryDisplayState.adjusted : EntryDisplayState.confirmed;
    case EntryStatus.pending:
      return differs ? EntryDisplayState.changed : EntryDisplayState.planned;
  }
}

String displayStateLabel(EntryDisplayState state) => switch (state) {
  EntryDisplayState.planned => 'Previsto',
  EntryDisplayState.changed => 'Alterado',
  EntryDisplayState.confirmed => 'Executado',
  EntryDisplayState.adjusted => 'Executado',
  EntryDisplayState.skipped => 'Removido deste mês',
};
