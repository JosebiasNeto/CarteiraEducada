import '../models/models.dart';

/// Despesa avulsa: saiu (ou vai sair) do caixa sem ser fixa nem anual do Mês
/// base. O Mês atual mostra todas numa linha só, como se fossem uma despesa.
bool isOneOffExpense(MonthEntry e) =>
    e.kind == EntryKind.expense &&
    (e.source == EntrySource.oneOff || e.source == EntrySource.adjustment) &&
    !e.isSkipped &&
    !e.isCardDetail &&
    !e.isInvestmentMove;
