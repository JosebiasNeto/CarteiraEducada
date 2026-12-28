/// Como tratamos os dados, nas palavras mostradas nas boas-vindas e em Sobre.
/// Só anuncie uma proteção depois que ela estiver ativa (docs/CRIPTOGRAFIA.md).
const storagePrivacyTopics = <(String, String)>[
  (
    'Onde ficam os dados',
    'Seus dados viajam criptografados e ficam guardados no Google Cloud, nos '
        'Estados Unidos, com o conteúdo financeiro embaralhado por uma chave '
        'própria de cada conta. Cada conta só enxerga os próprios dados.',
  ),
  (
    'Quem pode acessar',
    'Quem administra o Carteira Educada tem acesso técnico ao banco de dados. '
        'Esse acesso serve para manter o serviço funcionando e atender pedidos '
        'seus, nunca para vender dados ou fazer publicidade.',
  ),
  (
    'Senha de banco, nunca',
    'O Carteira Educada não pede nem guarda senha de banco.',
  ),
];

const controlPrivacyTopics = <(String, String)>[
  (
    'A IA que você conecta',
    'A IA que você conectar lê e grava os dados da sua conta. O que você conversa '
        'com ela segue a política de privacidade da empresa dela.',
  ),
  (
    'Desfazer',
    'Tudo o que a IA muda fica no Histórico da IA, e você pode desfazer.',
  ),
  (
    'Excluir quando quiser',
    'Em Configurações, "Excluir conta" apaga sua conta e seus dados financeiros. '
        'Para dúvidas e pedidos sobre seus dados, o contato está na política de '
        'privacidade.',
  ),
];
