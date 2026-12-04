/// Estrutura do arquivo único de backup e conversa com IA (formato v3).
///
/// Este catálogo é a fonte das descrições que vão no arquivo, da validação
/// da importação e do resumo mostrado antes de criar o relatório.
library;

const backupFormatVersion = 3;

enum BackupFieldType {
  id,
  cardRef,
  text,
  digits,
  cents,
  rate,
  day,
  monthOfYear,
  month,
  dateTime,
  flag,
  order,
  choice,
  versions,
}

class BackupField {
  const BackupField(
    this.key,
    this.type,
    this.description, {
    this.required = false,
    this.choices = const [],
    this.fallback,
    this.versioned = false,
  });

  final String key;
  final BackupFieldType type;
  final String description;
  final bool required;

  /// Valores aceitos, na mesma ordem do enum do domínio.
  final List<String> choices;

  /// Valor de um item novo quando o campo não vem.
  final Object? fallback;

  /// Também faz parte de cada registro de `versoesAnteriores`.
  final bool versioned;

  String get help {
    final format = switch (type) {
      BackupFieldType.id => 'Número inteiro.',
      BackupFieldType.cardRef => 'Id de um cartão da seção "cartoes" ou null.',
      BackupFieldType.text => 'Texto.',
      BackupFieldType.digits => 'Texto com até 4 números.',
      BackupFieldType.cents =>
        'Centavos, inteiro, zero ou mais (R\$ 1.500,00 = 150000).',
      BackupFieldType.rate =>
        'Centésimos de ponto percentual, inteiro de 0 a 10000 (13,75% = 1375).',
      BackupFieldType.day => 'Inteiro de 1 a 31.',
      BackupFieldType.monthOfYear => 'Inteiro de 1 a 12.',
      BackupFieldType.month => 'Mês no formato "AAAA-MM".',
      BackupFieldType.dateTime => 'Data e hora ISO 8601.',
      BackupFieldType.flag => 'true ou false.',
      BackupFieldType.order => 'Inteiro.',
      BackupFieldType.choice =>
        'Um destes textos: ${choices.map((c) => '"$c"').join(', ')}.',
      BackupFieldType.versions => 'Lista (normalmente vazia).',
    };
    return '${required ? 'Obrigatório' : 'Opcional'}. $format $description';
  }
}

class BackupSection {
  const BackupSection({
    required this.key,
    required this.title,
    required this.description,
    required this.howTo,
    required this.fields,
    this.example,
    this.idKey = 'id',
    this.single = false,
  });

  final String key;
  final String title;
  final String description;
  final String howTo;
  final List<BackupField> fields;
  final Map<String, Object?>? example;

  /// Campo que identifica o item. `null` se os itens não têm id.
  final String? idKey;

  /// Um único conjunto de valores, em vez de uma lista de itens.
  final bool single;

  String get rowsKey => single ? 'valores' : 'itens';

  Iterable<BackupField> get versionFields => fields.where((f) => f.versioned);

  bool get hasVersions =>
      fields.any((f) => f.type == BackupFieldType.versions);
}

const _id = BackupField(
  'id',
  BackupFieldType.id,
  'Identifica o item no arquivo. Mantenha o id dos itens que já existem; em '
      'item novo, use null.',
);
const _order = BackupField(
  'ordem',
  BackupFieldType.order,
  'Posição na lista.',
  fallback: 0,
);
const _name = BackupField(
  'nome',
  BackupFieldType.text,
  'Ex.: "Salário", "Aluguel".',
  required: true,
  versioned: true,
);
const _amount = BackupField(
  'valorCentavos',
  BackupFieldType.cents,
  'Valor do item.',
  required: true,
  versioned: true,
);
const _day = BackupField(
  'dia',
  BackupFieldType.day,
  'Dia em que acontece.',
  versioned: true,
);
const _paidWith = BackupField(
  'pagoNoCartaoId',
  BackupFieldType.cardRef,
  'Preencha se a despesa é paga no cartão; null se sai do caixa.',
  versioned: true,
);
const _investmentMove = BackupField(
  'movimentoInvestimento',
  BackupFieldType.flag,
  'true se a despesa é um depósito no investimento ou se a receita é um '
      'saque dele.',
  fallback: false,
  versioned: true,
);
const _validFrom = BackupField(
  'validoDesde',
  BackupFieldType.month,
  'Primeiro mês em que vale (null = desde sempre). Em item novo, use o mês '
      'atual.',
  versioned: true,
);
const _validTo = BackupField(
  'validoAte',
  BackupFieldType.month,
  'Último mês em que vale (null = sem fim). Para encerrar um item sem perder '
      'o histórico, preencha este campo em vez de apagar o item.',
  versioned: true,
);
const _versions = BackupField(
  'versoesAnteriores',
  BackupFieldType.versions,
  'Valores antigos do item, do mais velho para o mais novo, com os mesmos '
      'campos (sem id, ordem e versoesAnteriores). Cada um precisa de '
      'validoAte anterior ao validoDesde do seguinte.',
);
const _month = BackupField(
  'mes',
  BackupFieldType.month,
  'Mês em que conta.',
  required: true,
);
const _note = BackupField(
  'observacao',
  BackupFieldType.text,
  'Anotação livre.',
);

/// Na mesma ordem dos enums `FlowKind` e `EntryStatus`.
const backupFlowChoices = ['receita', 'despesa'];
const backupStatusChoices = ['previsto', 'executado', 'removido'];

const backupYieldChoices = ['rendimento', 'prejuizo'];
const backupOriginChoices = ['itemFixo', 'itemAnual', 'avulso', 'ajuste'];

const _originMonth = BackupField(
  'mesOrigem',
  BackupFieldType.month,
  'Só em pagamento que passou para outro mês: o mês original.',
);
const _origin = BackupField(
  'origem',
  BackupFieldType.choice,
  '"itemFixo" e "itemAnual" são previstos, criados pelo app. Em item novo, use '
      '"avulso".',
  fallback: 'avulso',
  choices: backupOriginChoices,
);
const _originId = BackupField(
  'origemId',
  BackupFieldType.id,
  'Id do item fixo ou anual. null em avulso e ajuste.',
);
const _entryName = BackupField(
  'nome',
  BackupFieldType.text,
  'Descrição.',
  required: true,
);
const _baseValue = BackupField(
  'valorBaseCentavos',
  BackupFieldType.cents,
  'Valor no mês base. Não altere; em item novo, omita.',
);
const _plannedValue = BackupField(
  'valorPrevistoCentavos',
  BackupFieldType.cents,
  'Valor esperado neste mês.',
  required: true,
);
const _actualValue = BackupField(
  'valorRealCentavos',
  BackupFieldType.cents,
  'Valor que aconteceu. null enquanto não se sabe.',
);
const _status = BackupField(
  'situacao',
  BackupFieldType.choice,
  '"executado" = recebido ou pago, e muda o valor investido. "removido" = não '
      'acontece neste mês e não soma.',
  fallback: 'previsto',
  choices: backupStatusChoices,
);
const _entryDay = BackupField('dia', BackupFieldType.day, 'Dia no mês.');

/// Todas as seções do arquivo, sempre exportadas, mesmo vazias.
const backupSections = [
  BackupSection(
    key: 'investimentoInicial',
    title: 'Valor investido inicial',
    single: true,
    description:
        'Quanto a pessoa tinha investido no começo de um mês. O valor investido '
        'depois disso é calculado pelo app: valor inicial + receitas executadas '
        '- despesas executadas + rendimentos - prejuízos.',
    howTo: 'Altere os campos em "valores". Pergunte o valor, o mês e o ano.',
    fields: [
      BackupField(
        'valorCentavos',
        BackupFieldType.cents,
        'Valor no começo do mês informado.',
        fallback: 0,
      ),
      BackupField(
        'mes',
        BackupFieldType.month,
        'Meses antes dele não contam no investimento. Não pode ser futuro.',
      ),
    ],
  ),
  BackupSection(
    key: 'metaInvestimento',
    title: 'Meta de investimento (legado)',
    single: true,
    description:
        'Não é mais usada. A meta mensal é a "Sobra para investir" do mês '
        'base (receitas − cartões − despesas), calculada pelo app.',
    howTo: 'Não altere. Para mudar o quanto sobra, mude o mês base.',
    fields: [
      BackupField(
        'valorMensalCentavos',
        BackupFieldType.cents,
        'Ignorado pelo app. Mantido só para ler arquivos antigos.',
        fallback: 0,
      ),
    ],
  ),
  BackupSection(
    key: 'projecao',
    title: 'Projeção',
    single: true,
    description:
        'Taxa dos juros compostos que projetam o patrimônio e a renda passiva.',
    howTo: 'Altere a taxa em "valores". O padrão do app é a Selic.',
    fields: [
      BackupField('taxaAnual', BackupFieldType.rate, 'Taxa de um ano.'),
      BackupField(
        'selicAtualizadaEm',
        BackupFieldType.dateTime,
        'Quando a taxa veio da Selic. Se mudar a taxa, use null.',
      ),
    ],
  ),
  BackupSection(
    key: 'cartoes',
    title: 'Cartões (mês base)',
    description: 'Cartões de crédito, sem limite de quantidade, cada um com '
        'a sua meta de gasto mensal. Cartão não é despesa fixa.',
    howTo:
        'Para cadastrar um cartão, pergunte o apelido, a meta mensal e o dia '
        'em que a fatura é paga. Os últimos dígitos são opcionais. Nunca peça '
        'o número completo. A fatura de cada mês é criada pelo app.',
    fields: [
      BackupField(
        'id',
        BackupFieldType.id,
        'Mantenha o id dos cartões que já existem. Em cartão novo, use null '
            'ou, se uma despesa nova for paga nele, um número que nenhum '
            'cartão use.',
      ),
      BackupField(
        'apelido',
        BackupFieldType.text,
        'Como a pessoa chama o cartão.',
        required: true,
        versioned: true,
      ),
      BackupField(
        'ultimosDigitos',
        BackupFieldType.digits,
        'Só o final do cartão.',
        versioned: true,
      ),
      BackupField(
        'metaCentavos',
        BackupFieldType.cents,
        'Quanto a pessoa quer gastar, no máximo, por mês neste cartão.',
        required: true,
        versioned: true,
      ),
      BackupField(
        'diaPagamento',
        BackupFieldType.day,
        'Dia em que a fatura é paga.',
        required: true,
        versioned: true,
      ),
      _validFrom,
      _validTo,
      _order,
      _versions,
    ],
    example: {
      'id': null,
      'apelido': 'Roxinho',
      'ultimosDigitos': '1234',
      'metaCentavos': 150000,
      'diaPagamento': 10,
      'validoDesde': '2026-12',
    },
  ),
  BackupSection(
    key: 'receitasFixas',
    title: 'Receitas fixas (mês base)',
    description: 'Receitas que se repetem todo mês.',
    howTo: 'Para cadastrar, pergunte o nome, o valor e o dia.',
    fields: [
      _id,
      _name,
      _amount,
      _day,
      _investmentMove,
      _validFrom,
      _validTo,
      _order,
      _versions,
    ],
    example: {
      'id': null,
      'nome': 'Salário',
      'valorCentavos': 500000,
      'dia': 5,
      'validoDesde': '2026-12',
    },
  ),
  BackupSection(
    key: 'despesasFixas',
    title: 'Despesas fixas (mês base)',
    description: 'Contas que se repetem todo mês, como aluguel e escola. Cartão '
        'e fatura não são despesas fixas e nunca entram aqui: cadastre o cartão '
        'em "cartoes".',
    howTo:
        'Para cadastrar, pergunte o nome, o valor, o dia e se é paga no cartão.',
    fields: [
      _id,
      _name,
      _amount,
      _day,
      _paidWith,
      _investmentMove,
      _validFrom,
      _validTo,
      _order,
      _versions,
    ],
    example: {
      'id': null,
      'nome': 'Aluguel',
      'valorCentavos': 200000,
      'dia': 10,
      'pagoNoCartaoId': null,
      'validoDesde': '2026-12',
    },
  ),
  BackupSection(
    key: 'itensAnuais',
    title: 'Itens anuais',
    description: 'Receitas e despesas que acontecem uma vez por ano e entram '
        'inteiras no mês delas.',
    howTo: 'Para cadastrar, pergunte o nome, o tipo, o valor inteiro e o mês.',
    fields: [
      _id,
      BackupField(
        'tipo',
        BackupFieldType.choice,
        '',
        required: true,
        choices: backupFlowChoices,
        versioned: true,
      ),
      _name,
      BackupField(
        'mesDoAno',
        BackupFieldType.monthOfYear,
        '1 = janeiro.',
        required: true,
        versioned: true,
      ),
      _amount,
      _day,
      _paidWith,
      _investmentMove,
      _validFrom,
      _validTo,
      _versions,
    ],
    example: {
      'id': null,
      'tipo': 'despesa',
      'nome': 'IPVA',
      'mesDoAno': 1,
      'valorCentavos': 180000,
      'dia': 20,
      'validoDesde': '2026-12',
    },
  ),
  BackupSection(
    key: 'receitasDosMeses',
    title: 'Receitas dos meses',
    idKey: null,
    description:
        'Receitas de cada mês, previstas e avulsas, dos meses anteriores aos '
        'próximos 12.',
    howTo:
        'Para cadastrar uma receita que só acontece num mês, crie um item com '
        'mes, nome e valorPrevistoCentavos (e o dia, se souber). Para tirar uma '
        'prevista de um mês, use situacao = "removido".',
    fields: [
      _month,
      _originMonth,
      _origin,
      _originId,
      _entryName,
      _baseValue,
      _plannedValue,
      _actualValue,
      _investmentMove,
      _status,
      _entryDay,
      _note,
    ],
    example: {
      'mes': '2026-12',
      'nome': 'Freela',
      'valorPrevistoCentavos': 80000,
      'dia': 15,
    },
  ),
  BackupSection(
    key: 'despesasDosMeses',
    title: 'Despesas dos meses',
    idKey: null,
    description:
        'Despesas de cada mês, previstas e avulsas, dos meses anteriores aos '
        'próximos 12. Faturas não são despesas: ficam em "faturasDosMeses".',
    howTo:
        'Para cadastrar uma despesa que só acontece num mês, crie um item com '
        'mes, nome e valorPrevistoCentavos (e o dia, se souber). Para tirar uma '
        'prevista de um mês, use situacao = "removido".',
    fields: [
      _month,
      _originMonth,
      _origin,
      _originId,
      _entryName,
      _baseValue,
      _plannedValue,
      _actualValue,
      _paidWith,
      _investmentMove,
      _status,
      _entryDay,
      _note,
    ],
    example: {
      'mes': '2026-12',
      'nome': 'Presente de Natal',
      'valorPrevistoCentavos': 20000,
      'dia': 20,
    },
  ),
  BackupSection(
    key: 'faturasDosMeses',
    title: 'Faturas dos meses',
    idKey: null,
    description: 'A fatura de cada cartão em cada mês.',
    howTo:
        'Não crie faturas: o app cria. Para informar o gasto, preencha '
        'valorAtualCentavos. Para mudar a meta, mude o cartão.',
    fields: [
      _month,
      _originMonth,
      BackupField(
        'cartaoId',
        BackupFieldType.id,
        'Id do cartão.',
        required: true,
      ),
      _entryName,
      BackupField(
        'metaCentavos',
        BackupFieldType.cents,
        'Meta do cartão neste mês.',
        required: true,
      ),
      BackupField(
        'valorPrevistoCentavos',
        BackupFieldType.cents,
        'Normalmente igual à meta.',
      ),
      BackupField(
        'valorAtualCentavos',
        BackupFieldType.cents,
        'Gasto informado até agora. null enquanto não se sabe.',
      ),
      _status,
      _entryDay,
      _note,
    ],
  ),
  BackupSection(
    key: 'rendimentosEPrejuizos',
    title: 'Rendimentos e prejuízos',
    idKey: null,
    description: 'Quanto o investimento rendeu ou perdeu em cada mês.',
    howTo: 'Para cadastrar, pergunte o tipo, o valor, o mês e o dia.',
    fields: [
      _month,
      BackupField(
        'tipo',
        BackupFieldType.choice,
        '',
        fallback: 'rendimento',
        choices: backupYieldChoices,
      ),
      BackupField(
        'valorCentavos',
        BackupFieldType.cents,
        'Quanto rendeu ou perdeu, sempre positivo.',
        required: true,
      ),
      BackupField('dia', BackupFieldType.day, 'Dia no mês.', required: true),
      _note,
    ],
    example: {
      'mes': '2026-12',
      'tipo': 'rendimento',
      'valorCentavos': 7500,
      'dia': 20,
      'observacao': 'CDB',
    },
  ),
];

/// Instruções que vão no topo do arquivo, para a IA que a pessoa já usa.
const backupAiInstructions = <String, Object?>{
  'oQueEEsteArquivo':
      'Um relatório completo do Carteira Educada, um app de organização financeira mensal que '
      'guarda tudo no celular. A pessoa exportou este arquivo para guardar como '
      'backup ou para conversar com você sobre as finanças dela. Você pode '
      'responder perguntas, sugerir melhorias e, se ela pedir mudanças, '
      'devolver um arquivo novo para ela importar no app.',
  'comoOAppFunciona': [
    'A pessoa monta um mês base: cartões com meta, despesas fixas, receitas '
        'fixas. O que sobra dele é o quanto se investe por mês, e o app calcula. A '
        'partir dele e dos itens anuais, o app '
        'cria o que está previsto em cada mês.',
    'Cartão e despesa fixa são coisas diferentes. O cartão tem uma meta, e a '
        'fatura dele entra no gasto do mês como fatura, não como despesa.',
    'Valor de um item do mês = valor real; se for null, o previsto. O que tem '
        'situacao "removido" não soma.',
    'Despesa com pagoNoCartaoId já está na fatura e não soma de novo.',
    'Enquanto a fatura não é paga, o gasto previsto dela é o maior entre a meta '
        'e o valor atual. Depois de paga, vale o valor atual.',
    'Só o que está "executado" muda o valor investido: a sobra entra e a falta '
        'sai. Rendimentos somam e prejuízos diminuem.',
    'Não existe reserva de emergência separada: o investimento é um saldo só.',
  ],
  'comoLerAsSecoes':
      'Cada seção tem "descricao", "comoCadastrar", "campos" (o que cada campo '
      'significa) e os dados em "itens" ou "valores". Lista vazia significa '
      'que não há nada cadastrado. "exemploDeItemNovo" é só um modelo, não é '
      'dado da pessoa.',
  'comoDevolverUmArquivo': [
    'O arquivo que você devolver vira um relatório NOVO e completo no app, do '
        'zero. Ele não é somado nem comparado com os dados que já estão lá.',
    'Por isso, devolva TODAS as seções e TODOS os itens, inclusive os que não '
        'mudaram, com todos os campos e o mesmo id. O que você deixar de fora '
        'não vai existir no relatório novo. Nunca devolva só o que mudou.',
    'Os dados são "itens" e "valores". Você pode omitir "instrucoesParaIA", '
        '"descricao", "comoCadastrar", "campos" e "exemploDeItemNovo".',
    'O relatório recebe o nome do arquivo, sem a extensão. Escolha um nome de '
        'arquivo que a pessoa reconheça.',
    'Pergunte o que faltar antes de cadastrar. Não invente valores.',
    'Devolva um arquivo .json válido, em UTF-8, sem comentários e sem "..." no '
        'lugar de dados.',
    'Mantenha "app" e "versaoFormato".',
    'Dinheiro é sempre inteiro em centavos: R\$ 1.500,00 é 150000. Nunca use '
        'ponto, vírgula ou texto.',
    'Para mudar um item fixo, anual ou cartão, mude só o item. Do mês atual em '
        'diante, o que está previsto e sem alteração acompanha sozinho.',
    'Para mudar só a partir de um mês futuro, copie os valores atuais para '
        '"versoesAnteriores", com validoAte no mês anterior à mudança, e '
        'preencha validoDesde com o mês da mudança.',
    'Para encerrar um item fixo, anual ou cartão, preencha validoAte.',
    'Não crie receitas, despesas ou faturas de um mês para itens fixos, anuais '
        'ou cartões novos: o app cria.',
    'O app confere o arquivo e mostra um resumo. O relatório só é criado com a '
        'confirmação da pessoa, e os outros relatórios não mudam.',
  ],
};
