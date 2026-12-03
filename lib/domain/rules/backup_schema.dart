/// Estrutura do arquivo único de backup e conversa com IA (formato v2).
///
/// Este catálogo é a fonte das descrições que vão no arquivo, da validação
/// da importação e dos textos da prévia.
library;

const backupFormatVersion = 2;

enum BackupFieldType {
  id,
  cardRef,
  text,
  digits,
  cents,
  signedCents,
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
    this.label,
    this.type,
    this.description, {
    this.required = false,
    this.choices = const {},
    this.fallback,
    this.versioned = false,
  });

  final String key;

  /// Nome do campo na prévia da importação.
  final String label;
  final BackupFieldType type;
  final String description;
  final bool required;

  /// Valor no arquivo → texto na prévia. Na mesma ordem do enum do domínio.
  final Map<String, String> choices;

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
      BackupFieldType.signedCents => 'Centavos, inteiro (pode ser negativo).',
      BackupFieldType.day => 'Inteiro de 1 a 31.',
      BackupFieldType.monthOfYear => 'Inteiro de 1 a 12.',
      BackupFieldType.month => 'Mês no formato "AAAA-MM".',
      BackupFieldType.dateTime => 'Data e hora ISO 8601.',
      BackupFieldType.flag => 'true ou false.',
      BackupFieldType.order => 'Inteiro.',
      BackupFieldType.choice =>
        'Um destes textos: ${choices.keys.map((c) => '"$c"').join(', ')}.',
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
  final String idKey;

  /// Um único conjunto de valores, em vez de uma lista de itens.
  final bool single;

  String get rowsKey => single ? 'valores' : 'itens';

  Iterable<BackupField> get versionFields => fields.where((f) => f.versioned);

  bool get hasVersions => versionFields.isNotEmpty;
}

const _id = BackupField(
  'id',
  'Id',
  BackupFieldType.id,
  'Identifica o item. Mantenha o id dos itens que já existem; em item novo, '
      'use null.',
);
const _order = BackupField(
  'ordem',
  'Ordem',
  BackupFieldType.order,
  'Posição na lista.',
  fallback: 0,
);
const _name = BackupField(
  'nome',
  'Nome',
  BackupFieldType.text,
  'Ex.: "Salário", "Aluguel".',
  required: true,
  versioned: true,
);
const _amount = BackupField(
  'valorCentavos',
  'Valor',
  BackupFieldType.cents,
  'Valor do item.',
  required: true,
  versioned: true,
);
const _day = BackupField(
  'dia',
  'Dia',
  BackupFieldType.day,
  'Dia em que acontece.',
  versioned: true,
);
const _paidWith = BackupField(
  'pagoNoCartaoId',
  'Paga no cartão',
  BackupFieldType.cardRef,
  'Preencha se a despesa é paga no cartão; null se sai do caixa.',
  versioned: true,
);
const _investmentMove = BackupField(
  'movimentoInvestimento',
  'Movimento do investimento',
  BackupFieldType.flag,
  'true se a despesa é um depósito no investimento ou se a receita é um '
      'saque dele.',
  fallback: false,
  versioned: true,
);
const _validFrom = BackupField(
  'validoDesde',
  'Vale desde',
  BackupFieldType.month,
  'Primeiro mês em que vale (null = desde sempre). Em item novo, use o mês '
      'atual.',
  versioned: true,
);
const _validTo = BackupField(
  'validoAte',
  'Vale até',
  BackupFieldType.month,
  'Último mês em que vale (null = sem fim). Para encerrar um item sem perder '
      'o histórico, preencha este campo em vez de apagar o item.',
  versioned: true,
);
const _versions = BackupField(
  'versoesAnteriores',
  'Histórico de valores',
  BackupFieldType.versions,
  'Valores antigos do item, do mais velho para o mais novo, com os mesmos '
      'campos (sem id, ordem e versoesAnteriores). Cada um precisa de '
      'validoAte anterior ao validoDesde do seguinte.',
);
const _month = BackupField(
  'mes',
  'Mês',
  BackupFieldType.month,
  'Mês em que conta.',
  required: true,
);
const _note = BackupField(
  'observacao',
  'Observação',
  BackupFieldType.text,
  'Anotação livre.',
);

const _flowChoices = {'receita': 'receita', 'despesa': 'despesa'};

/// Todas as seções do arquivo, sempre exportadas, mesmo vazias.
const backupSections = [
  BackupSection(
    key: 'configuracoes',
    title: 'Configurações',
    single: true,
    description: 'Configurações gerais do app.',
    howTo: 'Altere os campos em "valores".',
    fields: [
      BackupField(
        'primeiroMes',
        'Primeiro mês do app',
        BackupFieldType.month,
        'Meses antes dele não contam no investimento. Não pode ser futuro.',
      ),
    ],
  ),
  BackupSection(
    key: 'investimento',
    title: 'Investimento',
    single: true,
    description:
        'Saldo único chamado "Investimento". Saldo atual = valor inicial + '
        'resultado dos meses fechados + rendimentos.',
    howTo:
        'Altere o valor inicial em "valores". Depósitos são despesas e saques '
        'são receitas com movimentoInvestimento = true.',
    fields: [
      BackupField(
        'valorInicialCentavos',
        'Valor investido inicial',
        BackupFieldType.cents,
        'Quanto a pessoa tinha investido no começo do primeiro mês.',
        fallback: 0,
      ),
    ],
  ),
  BackupSection(
    key: 'cartoes',
    title: 'Cartões',
    description: 'Cartões de crédito, sem limite de quantidade, cada um com '
        'a sua meta de gasto mensal.',
    howTo:
        'Para cadastrar um cartão, pergunte o apelido, a meta mensal e o dia '
        'em que a fatura é paga. Os últimos dígitos são opcionais. Nunca peça '
        'o número completo. A fatura de cada mês é criada pelo app.',
    fields: [
      BackupField(
        'id',
        'Id',
        BackupFieldType.id,
        'Mantenha o id dos cartões que já existem. Em cartão novo, use null '
            'ou, se uma despesa nova for paga nele, um número que nenhum '
            'cartão use.',
      ),
      BackupField(
        'apelido',
        'Apelido',
        BackupFieldType.text,
        'Como a pessoa chama o cartão.',
        required: true,
        versioned: true,
      ),
      BackupField(
        'ultimosDigitos',
        'Últimos dígitos',
        BackupFieldType.digits,
        'Só o final do cartão.',
        versioned: true,
      ),
      BackupField(
        'metaCentavos',
        'Meta mensal',
        BackupFieldType.cents,
        'Quanto a pessoa quer gastar, no máximo, por mês neste cartão.',
        required: true,
        versioned: true,
      ),
      BackupField(
        'diaPagamento',
        'Dia de pagamento',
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
    title: 'Receitas fixas',
    description: 'Receitas que se repetem todo mês (mês base).',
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
    title: 'Despesas fixas',
    description: 'Despesas que se repetem todo mês (mês base). A fatura do '
        'cartão não entra aqui: ela vem da seção "cartoes".',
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
        'Tipo',
        BackupFieldType.choice,
        '',
        required: true,
        choices: _flowChoices,
        versioned: true,
      ),
      _name,
      BackupField(
        'mesDoAno',
        'Mês do ano',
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
    key: 'meses',
    title: 'Meses',
    idKey: 'mes',
    description: 'Meses já gravados e o retrato do fechamento de cada um.',
    howTo: 'Não altere. O app cria os meses, e só a pessoa fecha um mês, '
        'dentro do app.',
    fields: [
      _month,
      BackupField(
        'fechadoEm',
        'Fechado em',
        BackupFieldType.dateTime,
        'null = mês aberto.',
      ),
      BackupField(
        'resultadoInvestimentoCentavos',
        'Resultado no investimento',
        BackupFieldType.signedCents,
        'Quanto entrou no investimento (ou saiu dele) no fechamento.',
      ),
      BackupField(
        'saldoInvestimentoCentavos',
        'Saldo do investimento',
        BackupFieldType.signedCents,
        'Saldo do investimento no fim do mês fechado.',
      ),
    ],
  ),
  BackupSection(
    key: 'lancamentos',
    title: 'Lançamentos',
    description: 'O que está previsto e o que aconteceu em cada mês: '
        'receitas, despesas e faturas.',
    howTo:
        'Para cadastrar uma receita ou despesa que só acontece num mês, crie '
        'um item com mes, tipo, nome e valorPrevistoCentavos (e o dia, se '
        'souber). Para informar o gasto de uma fatura, preencha '
        'valorRealCentavos no lançamento dela. Não apague lançamentos que não '
        'são avulsos: use situacao = "naoOcorreu".',
    fields: [
      _id,
      _month,
      BackupField(
        'mesOrigem',
        'Mês de origem',
        BackupFieldType.month,
        'Só em pagamento que passou para outro mês: o mês original. Ao mover '
            'um lançamento, troque "mes" e preencha este campo.',
      ),
      BackupField(
        'tipo',
        'Tipo',
        BackupFieldType.choice,
        'Em item novo, use "receita" ou "despesa".',
        required: true,
        choices: {
          'receita': 'receita',
          'despesa': 'despesa',
          'fatura': 'fatura',
        },
      ),
      BackupField(
        'origem',
        'Origem',
        BackupFieldType.choice,
        'De onde veio. Em item novo, use "avulso".',
        fallback: 'avulso',
        choices: {
          'itemFixo': 'item fixo',
          'itemAnual': 'item anual',
          'cartao': 'cartão',
          'avulso': 'avulso',
          'ajuste': 'ajuste',
        },
      ),
      BackupField(
        'origemId',
        'Id de origem',
        BackupFieldType.id,
        'Id do item fixo, item anual ou cartão. null em avulso e ajuste.',
      ),
      _entryName,
      BackupField(
        'valorBaseCentavos',
        'Valor do mês base',
        BackupFieldType.cents,
        'Valor no mês base. Não altere; em item novo, omita.',
      ),
      BackupField(
        'valorPrevistoCentavos',
        'Previsto',
        BackupFieldType.cents,
        'Valor esperado neste mês.',
        required: true,
      ),
      BackupField(
        'valorRealCentavos',
        'Real',
        BackupFieldType.cents,
        'Valor que aconteceu. null enquanto não se sabe.',
      ),
      BackupField(
        'metaCentavos',
        'Meta',
        BackupFieldType.cents,
        'Só em fatura: a meta do cartão neste mês.',
      ),
      _entryPaidWith,
      _entryInvestmentMove,
      BackupField(
        'situacao',
        'Situação',
        BackupFieldType.choice,
        '"confirmado" = recebido ou pago. "naoOcorreu" fica fora da soma.',
        fallback: 'previsto',
        choices: {
          'previsto': 'previsto',
          'confirmado': 'confirmado',
          'naoOcorreu': 'não ocorreu',
        },
      ),
      _entryDay,
      _note,
    ],
    example: {
      'id': null,
      'mes': '2026-12',
      'tipo': 'despesa',
      'nome': 'Presente de Natal',
      'valorPrevistoCentavos': 20000,
      'dia': 20,
    },
  ),
  BackupSection(
    key: 'rendimentos',
    title: 'Rendimentos',
    description: 'Rendimentos do investimento. Perda não entra aqui: é uma '
        'despesa avulsa no mês.',
    howTo: 'Para cadastrar, pergunte o valor, o mês e o dia.',
    fields: [
      _id,
      _month,
      BackupField(
        'dia',
        'Dia',
        BackupFieldType.day,
        'Dia em que rendeu.',
        required: true,
      ),
      BackupField(
        'valorCentavos',
        'Valor',
        BackupFieldType.cents,
        'Quanto rendeu.',
        required: true,
      ),
      _note,
    ],
    example: {
      'id': null,
      'mes': '2026-12',
      'dia': 20,
      'valorCentavos': 7500,
      'observacao': 'CDB',
    },
  ),
];

const _entryName = BackupField(
  'nome',
  'Nome',
  BackupFieldType.text,
  'Descrição do lançamento.',
  required: true,
);
const _entryPaidWith = BackupField(
  'pagoNoCartaoId',
  'Paga no cartão',
  BackupFieldType.cardRef,
  'Despesa paga no cartão é só detalhe da fatura e não soma de novo.',
);
const _entryInvestmentMove = BackupField(
  'movimentoInvestimento',
  'Movimento do investimento',
  BackupFieldType.flag,
  'Depósito (despesa) ou saque (receita) do investimento.',
  fallback: false,
);
const _entryDay = BackupField(
  'dia',
  'Dia',
  BackupFieldType.day,
  'Dia no mês.',
);

/// Instruções que vão no topo do arquivo, para a IA que a pessoa já usa.
const backupAiInstructions = <String, Object?>{
  'oQueEEsteArquivo':
      'Dados do Carteira Educada, um app de organização financeira mensal que '
      'funciona sem internet. A pessoa exportou este arquivo para guardar como '
      'backup ou para conversar com você sobre as finanças dela. Você pode '
      'responder perguntas, sugerir melhorias e, se ela pedir mudanças, '
      'devolver um arquivo novo para ela importar no app.',
  'comoOAppFunciona': [
    'A pessoa monta um mês base: receitas fixas, despesas fixas e cartões com '
        'meta. A partir dele, o app cria os lançamentos de cada mês.',
    'Valor de um lançamento = valorRealCentavos; se for null, '
        'valorPrevistoCentavos. O que tem situacao "naoOcorreu" não soma; '
        'previsto e confirmado somam.',
    'Saldo do mês = receitas - despesas. Despesa com pagoNoCartaoId já está na '
        'fatura e não soma de novo.',
    'A fatura conta no mês em que é paga e vale a meta até ter o valor real.',
    'No fechamento do mês, a sobra vai para o investimento e o déficit sai '
        'dele. Mudar um mês fechado faz o app reabrir esse mês e os seguintes.',
    'Não existe reserva de emergência separada: o investimento é um saldo só.',
  ],
  'comoLerAsSecoes':
      'Cada seção tem "descricao", "comoCadastrar", "campos" (o que cada campo '
      'significa) e os dados em "itens" ou "valores". Lista vazia significa '
      'que não há nada cadastrado. "exemploDeItemNovo" é só um modelo, não é '
      'dado da pessoa.',
  'comoDevolverUmArquivo': [
    'Pergunte o que faltar antes de cadastrar. Não invente valores.',
    'Devolva um arquivo .json completo e válido, em UTF-8, sem comentários e '
        'sem "..." no lugar de dados.',
    'Mantenha "app" e "versaoFormato".',
    'Dinheiro é sempre inteiro em centavos: R\$ 1.500,00 é 150000. Nunca use '
        'ponto, vírgula ou texto.',
    'Item que sumir de uma lista será removido do app. Copie todos os itens '
        'que não mudaram, com o mesmo id.',
    'Seção que você não alterou pode ficar de fora do arquivo: o app mantém os '
        'dados atuais dela. Isso ajuda quando o arquivo é grande.',
    'Para mudar um item fixo ou cartão já neste mês, troque o valor dele. Para '
        'mudar só a partir de um mês futuro, copie os valores atuais para '
        '"versoesAnteriores", com validoAte no mês anterior à mudança, e '
        'preencha validoDesde com o mês da mudança.',
    'Não crie lançamentos para itens fixos, anuais ou faturas: o app cria.',
    'O app confere o arquivo e mostra uma prévia. Nada muda sem a confirmação '
        'da pessoa.',
  ],
};
