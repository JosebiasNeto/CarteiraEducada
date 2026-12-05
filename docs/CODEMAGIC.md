# CI/CD com Codemagic

O `codemagic.yaml` (na raiz) define dois workflows, ambos **manuais**:

| Workflow | Gera | Envia para |
|---|---|---|
| `android-release` | app bundle (`.aab`) assinado | Google Play, faixa **interna**, como rascunho |
| `ios-release` | `.ipa` assinado | **TestFlight** (sem enviar para análise) |

Os dois rodam `flutter analyze` e `flutter test` antes de gerar o build, e o número do build é o último da loja + 1. A liberação para o público (produção na Play e envio para análise na App Store) continua sendo feita na própria loja, com o OK do Neto.

## Uma conta para os quatro apps

`datapovoapp`, `meutimedelol`, `carteiraeducada` e `tarecco` ficam na mesma conta (ou time) do Codemagic. Cada repositório traz o próprio `codemagic.yaml`. As credenciais que valem para todos (conta de serviço do Google Play, chave da API do App Store Connect) ficam em **Teams > Team integrations** e **Team environment variables**, e cada app só tem a sua chave de assinatura.

## Pendências externas (nenhuma é código)

1. **Repositório remoto.** O Codemagic clona do GitHub, GitLab ou Bitbucket. Este projeto ainda não tem `origin`. Criar o repositório depende do OK do Neto.
2. **Conta no Codemagic**, com o time dos quatro apps, e este repositório adicionado como app (tipo Flutter, configuração por `codemagic.yaml`).
3. **Identificador definitivo (D9).** O `com.example.carteiraeducada` é provisório e as lojas não aceitam `com.example`. Troque em `android/app/build.gradle.kts` (`namespace` e `applicationId`), no Xcode (`PRODUCT_BUNDLE_IDENTIFIER`) e no `codemagic.yaml` (`PACKAGE_NAME`, `BUNDLE_ID` e `bundle_identifier`).
4. **Android:**
   - App criado no Play Console (US$ 25 de conta de desenvolvedor, uma vez).
   - **Conta de serviço** do Google Cloud com permissão no Play Console, e o JSON dela no grupo `google_play`, na variável `GCLOUD_SERVICE_ACCOUNT_CREDENTIALS`.
   - **Keystore de upload** em **Code signing identities > Android**, com o nome `carteira_educada_keystore` (ou ajuste o nome no yaml). Guarde uma cópia da keystore fora do Codemagic.
   - O primeiro envio de um app novo ao Play precisa ser feito à mão (o Play recusa por API o primeiro `.aab`). Depois disso o Codemagic envia sozinho.
5. **iOS:**
   - App criado no App Store Connect, com o identificador definitivo. Copie o **Apple ID** do app para `APP_STORE_APPLE_ID` no yaml.
   - **Chave da API do App Store Connect** (Usuários e acesso > Integrações), cadastrada no Codemagic como integração com o nome `codemagic`.
   - Assinatura: o Codemagic gera certificado e perfil de distribuição pela chave da API (Code signing identities > iOS, ou automático). O time Apple do projeto é `8VQ33F49NC`.
6. **Preço.** O app é pago (~R$ 19,90), sem teste grátis e sem compras no app. Configure isso nas lojas.

## Assinatura no Android

`android/app/build.gradle.kts` assina o release com a chave que o Codemagic injeta (`CM_KEYSTORE_PATH`, `CM_KEYSTORE_PASSWORD`, `CM_KEY_ALIAS`, `CM_KEY_PASSWORD`). Sem essas variáveis (build local), continua assinando com a chave de debug, então `flutter run --release` segue funcionando. Nunca versione a keystore.

## Para os outros três apps

Copie o `codemagic.yaml`, troque `PACKAGE_NAME`, `BUNDLE_ID`, `bundle_identifier`, o nome da keystore e `APP_STORE_APPLE_ID`, e acrescente o que o projeto exige (por exemplo, `firebase_options` ou `.env`). Os apps que usam Shorebird mantêm o patch OTA pelo script deles.
