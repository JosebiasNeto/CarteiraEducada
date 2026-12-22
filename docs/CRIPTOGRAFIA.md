# Criptografia dos dados do usuário

Estado: **implementada no código, ainda não ativada em produção** (D37). Sem as variáveis abaixo, o servidor funciona como antes, gravando em claro.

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
| ID embaralhado | cartões, fixas, anuais e lançamentos: `x` + HMAC-SHA256(`idKey`, `<coleção>\|<ID>`) em base64url, 32 caracteres |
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

Feito em 2026-12-22, em produção: proteção contra exclusão do banco ligada e chave mestra criada, com 120 dias de espera antes de qualquer destruição. **O servidor ainda não tem permissão para usar a chave** (papel `roles/cloudkms.cryptoKeyEncrypterDecrypter`, só nessa chave), e a recuperação de 7 dias segue desligada.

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

## Ainda não testado

- Emulador do Firestore e o servidor publicado. A chave real do Cloud KMS foi testada em 2026-12-22 com dados fictícios e banco em memória; os testes automáticos usam uma chave local.
- Saída da conta, limpeza e novo login em aparelho Android e iOS.
