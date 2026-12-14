# Lançamento nas lojas — auditoria de 14/12/2026

Versão `0.9.0+17`, id `app.web.carteiraeducada` (Android e iOS), nome "Carteira Educada". Modelo: app pago (~R$ 19,90), sem compras no app, sem conta, offline.

## Builds locais (14/12/2026)
- Android: `flutter build appbundle --release` OK, `build/app/outputs/bundle/release/app-release.aab` (62,9 MB), **assinado com a chave de DEBUG** (falta `android/key.properties`). O Play recusa esse AAB.
- iOS: `flutter build ipa --release` gerou `build/ios/archive/Runner.xcarchive` (168 MB), mas a exportação do IPA falhou: "No Accounts / No profiles for app.web.carteiraeducada". Falta conta Apple logada no Xcode (ou chave da API do App Store Connect com `-allowProvisioningUpdates`) e o perfil App Store do bundle id.
- `ios/ExportOptions.plist` (app-store-connect, time 8VQ33F49NC, assinatura automática) adicionado; o Fastfile já o usa por padrão.

## Pendências para publicar
1. Android: gerar keystore de upload do Carteira Educada, criar `android/key.properties` (modelo em `key.properties.example`), guardar backup da chave, gerar o AAB de novo (`fastlane android release` ou `shorebird release android`).
2. Play Console: criar o app como **pago**, perfil de pagamentos (comerciante), preço R$ 19,90, ficha (textos em `fastlane/metadata/android/pt-BR`), capturas, ícone 512, banner 1024x500, segurança dos dados ("nenhum dado coletado"), classificação etária, público-alvo, app financeiro (declaração), política `https://carteiraeducada.web.app/privacidade.html`. Conta pessoal criada depois de nov/2023 exige teste fechado (12 testadores, 14 dias) antes da produção.
3. Apple: Paid Apps Agreement + dados bancários e fiscais ativos, registrar o bundle id, criar o app no App Store Connect, preço, privacidade ("Data Not Collected"), classificação, capturas 6,9" (e iPad, já que o app aceita iPad), conta Apple no Xcode ou chave de API em `fastlane/.env`.
4. Exportação de criptografia: o app só usa criptografia isenta (SHA-256 do PIN, Keychain). Adicionar `ITSAppUsesNonExemptEncryption = false` ao Info.plist depois de resolver as alterações não commitadas de `ios/`, ou responder no App Store Connect.
5. Capturas de tela: `tool/screenshots/seed_main.dart` já tem os dados fictícios; falta gerar (simulador iPhone 6,9" e Android).
6. Launch image do iOS ainda é o placeholder do Flutter (aviso, não bloqueia).
7. Alterações não commitadas em `ios/` (migração do Flutter para UIScene/`FlutterImplicitEngineDelegate`, iOS mínimo 15.0, Podfile.lock): o build passa com elas; o Neto decide commitar.
