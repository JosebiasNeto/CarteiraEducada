import '../../core/month/month_key.dart';
import '../models/models.dart';

/// De 1 a 5 cartões ativos por mês.
const maxActiveCards = 5;

int activeCardCount(List<CreditCard> cards, MonthKey month) =>
    cards.where((c) => c.isActiveIn(month)).length;

/// Pode cadastrar mais um cartão ativo em `month`?
bool canAddCard(List<CreditCard> cards, MonthKey month) =>
    activeCardCount(cards, month) < maxActiveCards;
