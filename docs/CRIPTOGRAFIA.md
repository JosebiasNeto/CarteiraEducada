# Criptografia dos dados do usuário

Estado: **gravação criptografada por usuário ativada em produção em 2026-12-28** (D37). Novos dados financeiros gravados pelo servidor usam a chave própria da conta (KMS / AES-256-GCM).

## O que protege e o que não protege

Cada pessoa tem uma chave própria. O conteúdo financeiro é criptografado com ela antes de ser gravado no Firestore, então quem abrir o banco, um backup ou uma exportação vê só dados embaralhados.

**Não é criptografia de ponta a ponta.** O servidor precisa abrir os dados para atender a IA, e quem administra o projeto consegue, com as permissões certas, usar a chave. Nunca escreva para o usuário que "nem nós temos acesso". Só anuncie uma proteção depois que ela estiver ativa.

Continuam legíveis no banco: o identificador da conta, quais meses existem, os identificadores dos relatórios, as cores e o tema, a ordem dos itens, o mês do lançamento, a data e o estado "dispensado" dos insights e o número de sequência das ações.

## Formato v1

| Item | Definição |
|---|---|
| Chave da pessoa (DEK) | 32 bytes aleatórios, trancados pelo Cloud KMS (AAD `ce1\|dek\|<uid>`), em `userKeys/{uid}` (`{v, wrappedDek, createdAt}`) |
| Chaves derivadas | HKDF-SHA256: `encKey` (`ce/enc/v1`, a única que o app recebe) e `idKey` (`ce/id/v1`, só no servidor) |
| Documento | campo `enc` = `0x01` + nonce de 12 bytes + texto cifrado + tag de 16 bytes. AES-256-GCM, AAD `ce1\|<caminho físico do documento>` |
| Conteúdo | JSON `{"id": <ID lógico>, "data": {...}}` |
| Campos em claro | `sortOrder` (cartões, fixas), `monthKey` (lançamentos), `dismissed` e `createdAt` (insights), `seq` (ações) |
| ID embaralhado | cartões, fixas, anuais, lançamentos e perguntas: `x` + HMAC-SHA256(`idKey`, `<coleção>\|<ID>`) em base64url, 32 caracteres |
| `preferences/ui` | só os nomes usados como chave em `cardColors` e `categoryColors`: `enc1:` + base64url, AAD `ce1\|pref\|<mapa>` |

Documentos em claro continuam aceitos pelo servidor e pelo app. Se o mesmo item existir nos dois formatos, vale o criptografado. Servidor e app usam os mesmos vetores de teste, com dados fictícios: `test/fixtures/crypto_vectors.json`.

Código: `mcp-server/src/crypto/`, `mcp-server/src/engine/encrypted_store.ts`, `lib/data/crypto/`.

## No app

- A chave só é pedida ao servidor (`getDataKey`) quando aparece o primeiro dado criptografado, e fica no cofre do aparelho (Keychain ou Keystore).
- Sem a chave e sem internet, o app espera e tenta de novo; nunca mostra zeros no lugar dos dados.
- Um dado que não abre nem com a chave atualizada interrompe aquela lista, em vez de mostrar um total errado.
- Ao sair ou excluir a conta, o app apaga a chave e a cópia local do Firestore. Se a limpeza falhar, ela é refeita na próxima abertura ou no próximo login. Apagar a cópia não sobrescreve fisicamente o armazenamento do aparelho.

## Variáveis do servidor

| Variável | Efeito |
|---|---|
| `DATA_KEK_NAME` | Nome completo da chave no Cloud KMS. Ausente: sem criptografia por usuário |
| `DATA_ENCRYPTION_WRITE=true` | Passa a gravar criptografado. Exige `DATA_KEK_NAME` |

## Ordem de ativação (cada passo precisa do ok do Neto)

Feito em produção: passos 1 a 7 concluídos em 2026-12-28. O banco tem proteção contra exclusão e recuperação pontual de 7 dias (`POINT_IN_TIME_RECOVERY_ENABLED`). A chave mestra tem 120 dias de espera antes de qualquer destruição, e a conta de serviço das funções tem o papel `roles/cloudkms.cryptoKeyEncrypterDecrypter` só nessa chave. O app que lê os dois formatos (passo 4) saiu em 2026-12-24 como atualização da 1.0.1 (Android, patch 7; iPhone, patch 8). `DATA_ENCRYPTION_WRITE=true` foi ligado e publicado (passo 5), a simulação de migração confirmou 0 usuários em claro (passo 6) e a política de privacidade, a página de exclusão de conta e os textos de boas-vindas/Sobre foram atualizados (passo 7; o app recebe a atualização de texto na próxima versão, sem patch OTA automático). Falta apenas validar em Android e aparelho real usando a chave publicada do KMS.

`DATA_KEK_NAME=projects/carteiraeducada/locations/us/keyRings/carteira-educada/cryptoKeys/dados-usuarios`

1. Ligar no Firestore a proteção contra exclusão e a recuperação de 7 dias. A página de exclusão de conta precisa citar esses 7 dias.
2. Criar a chave no Cloud KMS, na mesma região do banco, com proteção contra destruição, e dar à conta de serviço das funções só a permissão de criptografar e descriptografar com essa chave.
3. Publicar servidor e regras com `DATA_KEK_NAME` e sem `DATA_ENCRYPTION_WRITE`.
4. Publicar o app que lê os dois formatos e esperar a atualização. **Versões antigas não abrem dados criptografados.**
5. Ligar `DATA_ENCRYPTION_WRITE=true`.
6. Fazer uma cópia de segurança e migrar uma conta de teste; depois, as demais.
7. Publicar a política de privacidade e o onboarding.

## Migração

Em `mcp-server/`, com `DATA_KEK_NAME` e `GOOGLE_CLOUD_QUOTA_PROJECT=carteiraeducada` definidos e credencial de administrador. Sem `--apply`, só conta os documentos:

```bash
npx tsx src/tools/migrate_encryption.ts --uid=<uid>
```

```bash
npx tsx src/tools/migrate_encryption.ts --uid=<uid> --apply --backup-confirmed
```

`--all` no lugar de `--uid` percorre todas as contas. O script pode ser interrompido e repetido, confere cada documento depois de gravar e nunca imprime conteúdo.

## Voltar atrás

Remova `DATA_ENCRYPTION_WRITE` e **mantenha `DATA_KEK_NAME`**: o servidor continua lendo os dois formatos e volta a gravar em claro o que for alterado.

**Perder a chave do KMS ou o documento `userKeys/{uid}` torna os dados irrecuperáveis.** Backups antigos também dependem deles.

## Testado e não testado

- **Testado em 2026-12-24**, no simulador de iPhone, com emuladores, dados fictícios e uma chave mestra local: 13 fluxos do app com a gravação criptografada ligada, incluindo conta com os dois formatos, `getDataKey` com usuário autenticado, saída que apaga a chave, novo login, Desfazer e exclusão da conta. A chave real do Cloud KMS foi testada em 2026-12-22 com dados fictícios e banco em memória.
- **Não testado:** Android, aparelho real e o uso da chave pelo servidor publicado, que só a usa com a gravação criptografada ligada ou quando a conta já tem chave.
