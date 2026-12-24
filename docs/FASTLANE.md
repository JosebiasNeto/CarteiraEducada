# CI/CD local no Mac com Fastlane + Shorebird

Os builds de release e os patches OTA (Over-The-Air) do **Carteira Educada** rodam localmente no Mac usando **Fastlane** junto com o **Shorebird** (`app_id` em `shorebird.yaml`).

- **Android:** `shorebird release android` gera o `.aab` assinado e o Fastlane envia para o Google Play (faixa `internal`, como rascunho por padrão).
- **iOS:** `shorebird release ios` gera o `.ipa` e o Fastlane envia para o **TestFlight** (sem enviar para análise da App Store).
- **Patches OTA:** `shorebird patch android` e `shorebird patch ios` publicam correções Dart sem novo envio às lojas.

A liberação final para produção (Google Play e análise da App Store) continua sendo feita manualmente na própria loja, com aprovação do Neto.

---

## 1. Pré-requisitos no Mac

- **Xcode** e Command Line Tools atualizados (para builds e assinatura iOS).
- **Fastlane** instalado via Homebrew (`brew install fastlane` — evita problemas com o Ruby do sistema).
- **Shorebird CLI** instalado e autenticado (`~/.shorebird/bin/shorebird`, organização `12475`).
- **Flutter SDK** no `PATH` (`~/src/flutter/bin`).

> **Nota sobre a versão do Flutter no Shorebird (`SHOREBIRD_FLUTTER_VERSION`):**
> O projeto Android usa Gradle `9.5.0` / AGP `9.3.1` / Kotlin `2.4.20` (built-in), alinhado ao Flutter `3.50.x` (`3.50.1` configurado como padrão em `fastlane/.env.example`, ou `latest` quando o Shorebird suportar `3.50.2+`).

---

## 2. Configuração inicial (feita uma vez no Mac)

1. **Variáveis do Fastlane:**
   Copie o modelo e preencha os dados reais:
   ```bash
   cp fastlane/.env.example fastlane/.env
   ```
   Principais variáveis:
   - `ANDROID_PACKAGE_NAME` e `IOS_BUNDLE_ID`: identificador definitivo do app (D9).
   - `GOOGLE_PLAY_JSON_KEY_FILE`: caminho do JSON da conta de serviço do Play Console (ex.: `fastlane/play-service-account.json`).
   - `APP_STORE_CONNECT_KEY_ID`, `APP_STORE_CONNECT_ISSUER_ID` e `APP_STORE_CONNECT_KEY_FILEPATH`: chave `.p8` da API do App Store Connect (ex.: `fastlane/AuthKey.p8`).
   - `APPLE_TEAM_ID`: já configurado como `8VQ33F49NC`.

2. **Assinatura Android:**
   Copie o modelo e aponte para sua keystore de upload:
   ```bash
   cp android/key.properties.example android/key.properties
   ```
   O `android/app/build.gradle.kts` lê `android/key.properties` (ou as variáveis `ANDROID_KEYSTORE_PATH`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` e `ANDROID_KEY_PASSWORD`). Sem nenhum dos dois, o build local continua assinando com a chave de debug.

> Nunca versione `fastlane/.env`, `android/key.properties`, arquivos `.json`, `.p8`, `.jks` ou `.keystore` (todos já estão no `.gitignore`).

---

## 3. Comandos do dia a dia

Execute sempre na raiz do repositório:

| Comando | O que faz |
|---|---|
| `fastlane check` | Roda `flutter pub get`, `flutter analyze --no-fatal-infos` e `flutter test` |
| `fastlane android release` | Valida o projeto, gera o `.aab` com Shorebird e envia para a faixa `internal` (rascunho) |
| `fastlane android release upload:false` | Gera o release Android no Shorebird/local sem enviar para o Google Play |
| `fastlane android release dry_run:true` | Simula o release Android (`shorebird release android --dry-run`) sem publicar |
| `fastlane ios release` | Valida o projeto, gera o `.ipa` com Shorebird e envia para o TestFlight |
| `fastlane ios release upload:false` | Gera o release iOS no Shorebird/local sem enviar para o TestFlight |
| `fastlane ios release dry_run:true` | Simula o release iOS (`shorebird release ios --dry-run`) sem publicar |
| `fastlane release_all` | Gera e envia Android e iOS em sequência (valida apenas uma vez) |
| `fastlane android patch` | Valida e publica patch OTA Android no canal `stable` para a release `latest` |
| `fastlane android patch release_version:0.8.3+16 track:beta` | Publica patch OTA Android para uma versão e canal específicos |
| `fastlane ios patch` | Valida e publica patch OTA iOS no canal `stable` para a release `latest` |
| `fastlane patch_all` | Publica patch OTA Android e iOS em sequência (valida apenas uma vez) |

Parâmetros úteis extras nas lanes:
- `skip_checks:true` — pula `flutter analyze` / `flutter test` quando você acabou de rodá-los.
- `build_name:X.Y.Z` e `build_number:N` — sobrescrevem a versão lida do `pubspec.yaml`.
- `draft:false` (Android release) — envia na faixa escolhida sem marcar como rascunho.
- `track:alpha` / `beta` (Android release ou patch) — muda a faixa do Play Console ou o canal do Shorebird.
- `allow_native_diffs:true` / `allow_asset_diffs:true` (patch) — repassa as flags homônimas ao `shorebird patch` quando necessário.

---

## 4. Pendências externas antes do primeiro envio às lojas

1. **Identificador definitivo (D9):** trocar o provisório `app.web.carteiraeducada` em `android/app/build.gradle.kts` (`namespace` e `applicationId`), no Xcode (`PRODUCT_BUNDLE_IDENTIFIER`) e no `fastlane/.env` (`ANDROID_PACKAGE_NAME` e `IOS_BUNDLE_ID`).
2. **Google Play Console:**
   - Criar o app pago (~R$ 19,90, sem teste grátis e sem compras no app).
   - Gerar e guardar com segurança a keystore de upload e preencher `android/key.properties`.
   - Configurar a conta de serviço do Google Cloud com acesso ao Play Console e salvar o JSON em `fastlane/`.
   - **Importante:** o primeiro `.aab` de um app novo no Google Play precisa ser enviado manualmente pelo navegador (a API do Play recusa o primeiro upload de um pacote inédito). Para gerar esse primeiro `.aab` assinado sem upload, rode `fastlane android release upload:false`. Depois do primeiro envio manual, `fastlane android release` passa a funcionar normalmente.
3. **App Store Connect:**
   - Criar o app com o Bundle ID definitivo e configurar o preço.
   - Gerar uma chave de API (`.p8`) em *Usuários e acesso > Integrações* e preencher `fastlane/.env`.

---

## 5. Nota sobre rede e privacidade

Além do botão **"Atualizar Selic"** (que consulta o Banco Central quando tocado pelo usuário), a engine do **Shorebird** faz consultas a `api.shorebird.dev` para verificar e baixar atualizações OTA do código Dart. Nenhuma dessas duas comunicações envia dados pessoais ou financeiros do usuário.

## Versão 1.0.2+21

- Gerada em 2026-12-24 da tag `release-1.0.2-21`, com Flutter 3.50.3. Arquivos em `.worktrees/release-1.0.2/` (`.aab` e `.ipa`), ainda não enviados às lojas.
- Compilada **sem** o `integration_test` no `pubspec.yaml`, com o `ios/Podfile` em iOS 15.0. Faça igual nos patches dela: o plugin acrescenta código nativo no iPhone e o Shorebird recusa o patch.
- A branch `release/1.0.2` só entra na `main` quando a 1.0.1 deixar de receber patches, porque muda o `AndroidManifest.xml` (`allowBackup="false"`).
- `latest` no Shorebird agora é a 1.0.2. Patch para quem está na loja usa `--release-version=1.0.1+20`.

## Origem de cada patch

Um patch pode sair de um commit separado da `main` quando ela já tem algo reservado para a próxima versão da loja. A tag na `origin` guarda o commit exato.

| Data | Release | Patches | Commit de origem | Fora do patch |
|---|---|---|---|---|
| 2026-12-24 | 1.0.1+20 | 7 (Android) e 8 (iOS) | `0c0b46f`, na `main` | nada |
| 2026-12-24 | 1.0.1+20 | 9 (Android) e 10 (iOS) | tag `patch-1.0.1-20-regras-lancamento` | boas-vindas de privacidade: reservadas para a 1.0.2 |

O Shorebird 1.6 envia a fonte de ícones junto do patch ("Uploading patch assets"), mas ainda não conferimos num aparelho se um ícone novo aparece. Até lá, compare os `Icons.*` do commit com os da release antes de publicar.
