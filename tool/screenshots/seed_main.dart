// Entrada só para gerar capturas de tela das lojas, com dados fictícios.
// Uso: flutter run -t tool/screenshots/seed_main.dart
import 'package:carteira_educada/app/app.dart';
import 'package:carteira_educada/app/setup.dart';
import 'package:carteira_educada/core/month/month_key.dart';
import 'package:carteira_educada/data/db/app_database.dart';
import 'package:carteira_educada/data/repositories/finance_repository.dart';
import 'package:carteira_educada/domain/models/models.dart';
import 'package:carteira_educada/domain/rules/backup_data.dart';
import 'package:material_ui/material_ui.dart';

const _nov = MonthKey(2026, 11);
const _dec = MonthKey(2026, 12);

List<MonthEntry> _month(MonthKey m, int id, {required bool done}) {
  MonthEntry e(
    int i,
    EntryKind k,
    EntrySource s,
    int? sid,
    String n,
    int base, {
    int? actual,
    int? goal,
    EntryStatus st = EntryStatus.pending,
  }) => MonthEntry(
    id: id + i,
    monthKey: m,
    kind: k,
    source: s,
    sourceId: sid,
    name: n,
    baseCents: base,
    plannedCents: base,
    actualCents: actual,
    goalCents: goal,
    status: st,
  );
  final ok = done ? EntryStatus.done : EntryStatus.pending;
  return [
    e(0, EntryKind.income, EntrySource.recurring, 1, 'Salário', 850000,
        actual: done ? 850000 : null, st: EntryStatus.done),
    e(1, EntryKind.expense, EntrySource.recurring, 2, 'Aluguel', 220000,
        actual: done ? 220000 : null, st: EntryStatus.done),
    e(2, EntryKind.expense, EntrySource.recurring, 3, 'Mercado', 140000,
        actual: done ? 132000 : null, st: ok),
    e(3, EntryKind.expense, EntrySource.recurring, 4, 'Internet', 12000,
        actual: done ? 12000 : null, st: EntryStatus.done),
    e(4, EntryKind.card, EntrySource.card, 1, 'Roxinho •1234', 180000,
        actual: 124000, goal: 180000, st: ok),
    e(5, EntryKind.card, EntrySource.card, 2, 'Azulzinho •5678', 120000,
        actual: 98000, goal: 120000, st: ok),
  ];
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase();
  final repo = FinanceRepository(db);
  await repo.bootstrap();
  final reports = await repo.readReports();
  if (reports.length == 1 && (await repo.readRecurring()).isEmpty) {
    final id = await repo.createReport(
      'Exemplo',
      BackupData(
        appVersion: backupAppVersion,
        settings: const {
          settingFirstMonth: '202611',
          settingInitialInvestment: '2500000',
          settingAnnualRate: '1200',
        },
        cards: const [
          CreditCard(id: 1, nickname: 'Roxinho', lastDigits: '1234', goalCents: 180000),
          CreditCard(id: 2, nickname: 'Azulzinho', lastDigits: '5678', goalCents: 120000),
        ],
        recurringItems: const [
          RecurringItem(id: 1, kind: FlowKind.income, name: 'Salário', amountCents: 850000),
          RecurringItem(id: 2, kind: FlowKind.expense, name: 'Aluguel', amountCents: 220000),
          RecurringItem(id: 3, kind: FlowKind.expense, name: 'Mercado', amountCents: 140000),
          RecurringItem(id: 4, kind: FlowKind.expense, name: 'Internet', amountCents: 12000),
        ],
        annualItems: const [],
        months: const [_nov, _dec],
        entries: [..._month(_nov, 1, done: true), ..._month(_dec, 20, done: false)],
        investmentMoves: const [
          InvestmentMove(id: 1, monthKey: _nov, amountCents: 18000, note: 'Rendimento'),
        ],
      ),
    );
    await repo.selectReport(id);
  }
  await db.close();
  await setupDependencies();
  runApp(const CarteiraEducadaApp());
}
