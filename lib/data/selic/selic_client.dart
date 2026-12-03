import 'dart:convert';
import 'dart:io';

import '../../domain/rules/investment_projection.dart';

/// Busca a Selic atual, em centésimos de ponto percentual (13,75% = 1375).
/// Lança exceção se não conseguir.
typedef SelicFetcher = Future<int> Function();

/// Meta Selic, série 432 do Banco Central.
final _selicUri = Uri.parse(
  'https://api.bcb.gov.br/dados/serie/bcdata.sgs.432/dados/ultimos/1'
  '?formato=json',
);

/// A única chamada de rede do app. Só roda quando a pessoa toca em
/// "Atualizar Selic", e não envia nenhum dado dela.
Future<int> fetchSelic() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    return await _read(client).timeout(const Duration(seconds: 15));
  } finally {
    client.close(force: true);
  }
}

Future<int> _read(HttpClient client) async {
  final response = await (await client.getUrl(_selicUri)).close();
  final body = await response.transform(utf8.decoder).join();
  final rate = response.statusCode == HttpStatus.ok
      ? parseSelicResponse(body)
      : null;
  if (rate == null) {
    throw HttpException('Resposta inesperada', uri: _selicUri);
  }
  return rate;
}
