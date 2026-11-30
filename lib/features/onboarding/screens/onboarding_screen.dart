import 'package:flutter/material.dart';

import '../../../app/setup.dart';
import '../../../core/money/money.dart';
import '../../../domain/models/models.dart';
import '../../../domain/rules/card_rules.dart';
import '../../settings/store/base_store.dart';
import '../../shared/widgets/form_fields.dart';

/// Assistente de primeiro uso: saldo inicial do investimento, receitas fixas,
/// cartões com meta e dia, e despesas fixas do mês base. Tudo é editável depois.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _totalSteps = 4;

  var _step = 0;
  var _saving = false;
  var _nextDraftCardId = -1;

  final _initialCtrl = TextEditingController(text: '0,00');
  final _initialFormKey = GlobalKey<FormState>();

  final _incomeName = TextEditingController();
  final _incomeValue = TextEditingController();
  final _incomeDay = TextEditingController();
  final _incomeFormKey = GlobalKey<FormState>();

  final _cardName = TextEditingController();
  final _cardDigits = TextEditingController();
  final _cardGoal = TextEditingController();
  final _cardDay = TextEditingController();
  final _cardFormKey = GlobalKey<FormState>();

  final _expenseName = TextEditingController();
  final _expenseValue = TextEditingController();
  final _expenseDay = TextEditingController();
  final _expenseFormKey = GlobalKey<FormState>();
  int? _expenseCardId;
  var _expenseDeposit = false;

  final _incomes = <RecurringItem>[];
  final _cards = <CreditCard>[];
  final _expenses = <RecurringItem>[];

  @override
  void dispose() {
    _initialCtrl.dispose();
    _incomeName.dispose();
    _incomeValue.dispose();
    _incomeDay.dispose();
    _cardName.dispose();
    _cardDigits.dispose();
    _cardGoal.dispose();
    _cardDay.dispose();
    _expenseName.dispose();
    _expenseValue.dispose();
    _expenseDay.dispose();
    super.dispose();
  }

  void _addIncome() {
    if (!_incomeFormKey.currentState!.validate()) return;
    setState(() {
      _incomes.add(
        RecurringItem(
          id: 0,
          kind: FlowKind.income,
          name: _incomeName.text.trim(),
          amountCents: parseCents(_incomeValue.text)!,
          day: parseDay(_incomeDay.text),
          sortOrder: _incomes.length,
        ),
      );
      _incomeName.clear();
      _incomeValue.clear();
      _incomeDay.clear();
    });
  }

  void _addCard() {
    if (_cards.length >= maxActiveCards) return;
    if (!_cardFormKey.currentState!.validate()) return;
    final digits = _cardDigits.text.trim();
    setState(() {
      _cards.add(
        CreditCard(
          id: _nextDraftCardId--,
          nickname: _cardName.text.trim(),
          lastDigits: digits.isEmpty ? null : digits,
          goalCents: parseCents(_cardGoal.text)!,
          paymentDay: parseDay(_cardDay.text)!,
          sortOrder: _cards.length,
        ),
      );
      _cardName.clear();
      _cardDigits.clear();
      _cardGoal.clear();
      _cardDay.clear();
    });
  }

  void _removeCard(CreditCard card) {
    setState(() {
      _cards.remove(card);
      if (_expenseCardId == card.id) _expenseCardId = null;
      for (var i = 0; i < _expenses.length; i++) {
        final e = _expenses[i];
        if (e.paidWithCardId == card.id) {
          _expenses[i] = RecurringItem(
            id: e.id,
            kind: e.kind,
            name: e.name,
            amountCents: e.amountCents,
            day: e.day,
            isInvestmentMove: e.isInvestmentMove,
            sortOrder: e.sortOrder,
          );
        }
      }
    });
  }

  void _addExpense() {
    if (!_expenseFormKey.currentState!.validate()) return;
    setState(() {
      _expenses.add(
        RecurringItem(
          id: 0,
          kind: FlowKind.expense,
          name: _expenseName.text.trim(),
          amountCents: parseCents(_expenseValue.text)!,
          day: parseDay(_expenseDay.text),
          paidWithCardId: _expenseDeposit ? null : _expenseCardId,
          isInvestmentMove: _expenseDeposit,
          sortOrder: _expenses.length,
        ),
      );
      _expenseName.clear();
      _expenseValue.clear();
      _expenseDay.clear();
      _expenseCardId = null;
      _expenseDeposit = false;
    });
  }

  void _nextStep() {
    if (_step == 0 && !_initialFormKey.currentState!.validate()) return;
    setState(() => _step++);
  }

  Future<void> _finish({bool skip = false}) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final base = getIt<BaseStore>();
      if (skip) {
        await base.completeOnboarding();
      } else {
        final initialCents = parseCents(_initialCtrl.text) ?? 0;
        await base.completeOnboarding(
          initialInvestmentCents: initialCents,
          cards: _cards,
          recurring: [..._incomes, ..._expenses],
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final titles = [
      'Investimento inicial',
      'Receitas fixas',
      'Cartões de crédito',
      'Despesas fixas',
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Carteira Educada'),
        actions: [
          TextButton(
            key: const Key('onboarding-skip'),
            onPressed: _saving ? null : () => _finish(skip: true),
            child: const Text('Pular'),
          ),
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(value: (_step + 1) / _totalSteps),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Passo ${_step + 1} de $_totalSteps · ${titles[_step]}',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: cs.primary),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: switch (_step) {
                0 => _buildInitialStep(context),
                1 => _buildIncomesStep(context),
                2 => _buildCardsStep(context),
                _ => _buildExpensesStep(context),
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                children: [
                  if (_step > 0)
                    OutlinedButton(
                      key: const Key('onboarding-back'),
                      onPressed: _saving ? null : () => setState(() => _step--),
                      child: const Text('Voltar'),
                    ),
                  const Spacer(),
                  if (_step < _totalSteps - 1)
                    FilledButton(
                      key: const Key('onboarding-next'),
                      onPressed: _saving ? null : _nextStep,
                      child: const Text('Próximo'),
                    )
                  else
                    FilledButton.icon(
                      key: const Key('onboarding-finish'),
                      icon: const Icon(Icons.check),
                      label: const Text('Concluir'),
                      onPressed: _saving ? null : () => _finish(),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInitialStep(BuildContext context) {
    return Form(
      key: _initialFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Monte seu mês base uma vez. Todo mês já abre preenchido — você só confirma o que aconteceu e fecha o mês.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),
          MoneyField(
            key: const Key('onboarding-initial'),
            controller: _initialCtrl,
            label: 'Saldo inicial do investimento (R\$)',
          ),
          const SizedBox(height: 8),
          Text(
            'Pode deixar R\$ 0,00 e alterar depois em Configurações. Tudo aqui é editável.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildIncomesStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Cadastre as receitas que se repetem todo mês (ex.: salário). Você pode adicionar mais depois.',
        ),
        const SizedBox(height: 12),
        Form(
          key: _incomeFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('onboarding-income-name'),
                controller: _incomeName,
                decoration: const InputDecoration(
                  labelText: 'Nome (ex.: Salário)',
                ),
                validator: _required,
              ),
              MoneyField(
                key: const Key('onboarding-income-value'),
                controller: _incomeValue,
              ),
              DayField(
                key: const Key('onboarding-income-day'),
                controller: _incomeDay,
                label: 'Dia (opcional)',
              ),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                key: const Key('onboarding-add-income'),
                icon: const Icon(Icons.add),
                label: const Text('Adicionar receita'),
                onPressed: _addIncome,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final i in _incomes)
          Card(
            child: ListTile(
              title: Text(i.name),
              subtitle: i.day != null ? Text('dia ${i.day}') : null,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(formatCents(i.amountCents)),
                  IconButton(
                    tooltip: 'Remover',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => setState(() => _incomes.remove(i)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCardsStep(BuildContext context) {
    final canAdd = _cards.length < maxActiveCards;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Cadastre até $maxActiveCards cartões com a meta mensal e o dia de pagamento da fatura.',
        ),
        const SizedBox(height: 12),
        Form(
          key: _cardFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('onboarding-card-name'),
                controller: _cardName,
                decoration: const InputDecoration(
                  labelText: 'Apelido (ex.: Roxinho)',
                ),
                validator: _required,
              ),
              TextFormField(
                key: const Key('onboarding-card-digits'),
                controller: _cardDigits,
                maxLength: 4,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Últimos 4 dígitos (opcional)',
                ),
              ),
              MoneyField(
                key: const Key('onboarding-card-goal'),
                controller: _cardGoal,
                label: 'Meta mensal (R\$)',
              ),
              DayField(
                key: const Key('onboarding-card-day'),
                controller: _cardDay,
                label: 'Dia de pagamento',
                required: true,
              ),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                key: const Key('onboarding-add-card'),
                icon: const Icon(Icons.add),
                label: Text(
                  canAdd
                      ? 'Adicionar cartão (${_cards.length} de $maxActiveCards)'
                      : 'Limite de $maxActiveCards cartões atingido',
                ),
                onPressed: canAdd ? _addCard : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final c in _cards)
          Card(
            child: ListTile(
              leading: const Icon(Icons.credit_card),
              title: Text(c.label),
              subtitle: Text(
                'meta ${formatCents(c.goalCents)} · paga dia ${c.paymentDay}',
              ),
              trailing: IconButton(
                tooltip: 'Remover',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _removeCard(c),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildExpensesStep(BuildContext context) {
    final validCard = _cards.any((c) => c.id == _expenseCardId)
        ? _expenseCardId
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Cadastre as contas fixas do mês (aluguel, internet, assinaturas). Despesas no cartão aparecem como detalhe da fatura.',
        ),
        const SizedBox(height: 12),
        Form(
          key: _expenseFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('onboarding-expense-name'),
                controller: _expenseName,
                decoration: const InputDecoration(
                  labelText: 'Nome (ex.: Aluguel)',
                ),
                validator: _required,
              ),
              MoneyField(
                key: const Key('onboarding-expense-value'),
                controller: _expenseValue,
              ),
              DayField(
                key: const Key('onboarding-expense-day'),
                controller: _expenseDay,
                label: 'Dia',
                required: true,
              ),
              if (!_expenseDeposit && _cards.isNotEmpty)
                DropdownButtonFormField<int?>(
                  key: const Key('onboarding-expense-card'),
                  initialValue: validCard,
                  decoration: const InputDecoration(labelText: 'Pagamento'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('No caixa'),
                    ),
                    for (final c in _cards)
                      DropdownMenuItem(
                        value: c.id,
                        child: Text('Paga no cartão ${c.label}'),
                      ),
                  ],
                  onChanged: (v) => setState(() => _expenseCardId = v),
                ),
              if (validCard == null)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Depósito no investimento'),
                  value: _expenseDeposit,
                  onChanged: (v) => setState(() => _expenseDeposit = v),
                ),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                key: const Key('onboarding-add-expense'),
                icon: const Icon(Icons.add),
                label: const Text('Adicionar despesa'),
                onPressed: _addExpense,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final e in _expenses)
          Card(
            child: ListTile(
              title: Text(e.name),
              subtitle: Text(
                [
                  if (e.day != null) 'dia ${e.day}',
                  if (e.paidWithCardId != null)
                    'no cartão ${_cards.where((c) => c.id == e.paidWithCardId).firstOrNull?.label ?? ''}',
                  if (e.isInvestmentMove) 'depósito no investimento',
                ].join(' · '),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(formatCents(e.amountCents)),
                  IconButton(
                    tooltip: 'Remover',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => setState(() => _expenses.remove(e)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

String? _required(String? v) =>
    v == null || v.trim().isEmpty ? 'Campo obrigatório' : null;
