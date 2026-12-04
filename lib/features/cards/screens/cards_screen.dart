import 'package:flutter/material.dart';
import 'package:signals/signals_flutter.dart';

import '../../../app/setup.dart';
import '../../../domain/models/models.dart';
import '../../home/store/month_store.dart';
import '../../shared/widgets/entry_section.dart';

/// Sem uso desde a 0.7.2: os cartões só aparecem no Início.
class CardsSection extends StatelessWidget {
  const CardsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final store = getIt<MonthStore>();
    return Watch(
      (context) => EntrySection(
        title: 'Cartões',
        emptyText: 'Cadastre os cartões em Mês base.',
        entries: store.entries.value.where((e) => e.kind == EntryKind.card),
      ),
    );
  }
}
