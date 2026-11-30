import 'package:get_it/get_it.dart';

import '../core/month/month_key.dart';
import '../data/db/app_database.dart';
import '../data/repositories/finance_repository.dart';
import '../features/home/store/month_store.dart';
import '../features/investments/store/investment_store.dart';
import '../features/settings/store/base_store.dart';

final getIt = GetIt.instance;

/// Registra banco, repositório e stores. Nos testes, passe um banco em
/// memória e um "hoje" fixo.
Future<void> setupDependencies({
  AppDatabase? database,
  MonthKey Function()? today,
}) async {
  await getIt.reset();
  final db = database ?? AppDatabase();
  final repository = FinanceRepository(db, today: today);
  await repository.bootstrap();

  final base = BaseStore(repository: repository)..startListening();
  final investment = InvestmentStore(repository: repository, base: base)
    ..startListening();
  final month = MonthStore(
    repository: repository,
    base: base,
    investment: investment,
  )..startListening();

  getIt
    ..registerSingleton<AppDatabase>(db, dispose: (d) => d.close())
    ..registerSingleton<FinanceRepository>(repository)
    ..registerSingleton<BaseStore>(base, dispose: (s) => s.dispose())
    ..registerSingleton<InvestmentStore>(
      investment,
      dispose: (s) => s.dispose(),
    )
    ..registerSingleton<MonthStore>(month, dispose: (s) => s.dispose());
}
