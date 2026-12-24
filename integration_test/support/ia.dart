import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:carteira_educada/data/firebase/firebase_bootstrap.dart';
import 'package:crypto/crypto.dart';

/// Cliente MCP real por HTTP com fluxo OAuth 2.1 + PKCE S256 no servidor local.
class ClienteIa {
  ClienteIa._({required this.baseUrl, required this.accessToken});

  final String baseUrl;
  final String accessToken;
  var _nextId = 1;

  static const _redirectUri = 'http://127.0.0.1:8789/cb';

  static String get _defaultBaseUrl =>
      'http://${FirebaseBootstrap.emulatorHost}:8787';

  static String _gerarVerifier() {
    final rng = Random.secure();
    final bytes = List<int>.generate(32, (_) => rng.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  static String _gerarChallenge(String verifier) {
    final digest = sha256.convert(utf8.encode(verifier));
    return base64UrlEncode(digest.bytes).replaceAll('=', '');
  }

  /// Registra um cliente, confirma autorização com o `idToken` e troca por `access_token`.
  static Future<ClienteIa> conectar(
    String idToken, {
    String nome = 'IA E2E',
    String? baseUrl,
  }) async {
    final base = (baseUrl ?? _defaultBaseUrl).replaceAll(RegExp(r'/+$'), '');
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      // 1. Dynamic Client Registration
      final regReq = await client.postUrl(Uri.parse('$base/oauth/register'));
      regReq.headers.contentType = ContentType.json;
      regReq.write(
        jsonEncode(<String, Object>{
          'client_name': nome,
          'redirect_uris': const <String>[_redirectUri],
        }),
      );
      final regRes = await regReq.close();
      final regBody = await utf8.decodeStream(regRes);
      if (regRes.statusCode != 201) {
        throw StateError('register falhou (${regRes.statusCode}): $regBody');
      }
      final clientId = (jsonDecode(regBody) as Map<String, dynamic>)['client_id']
          as String;

      // 2. PKCE S256
      final verifier = _gerarVerifier();
      final challenge = _gerarChallenge(verifier);

      // 3. Confirmação de autorização sem seguir redirect para capturar `code`
      final authReq = await client.postUrl(
        Uri.parse('$base/oauth/authorize/confirm'),
      );
      authReq.followRedirects = false;
      authReq.headers.contentType = ContentType(
        'application',
        'x-www-form-urlencoded',
      );
      authReq.write(
        Uri(
          queryParameters: <String, String>{
            'client_id': clientId,
            'redirect_uri': _redirectUri,
            'state': 'e2e',
            'code_challenge': challenge,
            'code_challenge_method': 'S256',
            'id_token': idToken,
          },
        ).query,
      );
      final authRes = await authReq.close();
      final authBody = await utf8.decodeStream(authRes);
      if (authRes.statusCode != 302 && authRes.statusCode != 303) {
        throw StateError(
          'authorize/confirm falhou (${authRes.statusCode}): $authBody',
        );
      }
      final location = authRes.headers.value(HttpHeaders.locationHeader);
      if (location == null || location.isEmpty) {
        throw StateError('authorize/confirm sem header Location.');
      }
      final code = Uri.parse(location).queryParameters['code'];
      if (code == null || code.isEmpty) {
        throw StateError('Redirect sem code: $location');
      }

      // 4. Troca por access_token
      final tokenReq = await client.postUrl(Uri.parse('$base/oauth/token'));
      tokenReq.headers.contentType = ContentType.json;
      tokenReq.write(
        jsonEncode(<String, String>{
          'grant_type': 'authorization_code',
          'code': code,
          'client_id': clientId,
          'redirect_uri': _redirectUri,
          'code_verifier': verifier,
        }),
      );
      final tokenRes = await tokenReq.close();
      final tokenBody = await utf8.decodeStream(tokenRes);
      if (tokenRes.statusCode != 200) {
        throw StateError('token falhou (${tokenRes.statusCode}): $tokenBody');
      }
      final accessToken =
          (jsonDecode(tokenBody) as Map<String, dynamic>)['access_token']
              as String;
      return ClienteIa._(baseUrl: base, accessToken: accessToken);
    } finally {
      client.close(force: true);
    }
  }

  Future<({int status, String body, String contentType})> _postMcp(
    Map<String, Object?> payload,
  ) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client.postUrl(Uri.parse('$baseUrl/mcp'));
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');
      req.headers.contentType = ContentType.json;
      req.headers.set(
        HttpHeaders.acceptHeader,
        'application/json, text/event-stream',
      );
      req.write(jsonEncode(payload));
      final res = await req.close();
      final body = await utf8.decodeStream(res);
      final contentType = res.headers.contentType?.mimeType ?? '';
      return (status: res.statusCode, body: body, contentType: contentType);
    } finally {
      client.close(force: true);
    }
  }

  /// Chama `tools/list` e devolve apenas o código HTTP (útil para validar 401 após exclusão).
  Future<int> statusToolsList() async {
    final resp = await _postMcp(<String, Object?>{
      'jsonrpc': '2.0',
      'id': _nextId++,
      'method': 'tools/list',
      'params': const <String, Object?>{},
    });
    return resp.status;
  }

  /// Chama uma tool MCP e devolve o objeto JSON retornado pelo servidor.
  Future<Map<String, dynamic>> chamarTool(
    String name, [
    Map<String, dynamic> arguments = const <String, dynamic>{},
  ]) async {
    final resp = await _postMcp(<String, Object?>{
      'jsonrpc': '2.0',
      'id': _nextId++,
      'method': 'tools/call',
      'params': <String, Object?>{'name': name, 'arguments': arguments},
    });
    if (resp.status != 200) {
      throw StateError('Tool $name HTTP ${resp.status}: ${resp.body}');
    }

    final rpc = _extrairJsonRpc(resp.body, resp.contentType);
    if (rpc.containsKey('error')) {
      throw StateError('Tool $name erro JSON-RPC: ${rpc['error']}');
    }
    final result = rpc['result'] as Map<String, dynamic>?;
    if (result == null) {
      throw StateError('Tool $name sem result: ${resp.body}');
    }
    if (result['isError'] == true) {
      throw StateError('Tool $name falhou: ${result['content']}');
    }
    final content = result['content'] as List<dynamic>?;
    if (content == null || content.isEmpty) {
      return const <String, dynamic>{};
    }
    final first = content.first as Map<String, dynamic>;
    final text = first['text'] as String? ?? '';
    if (text.isEmpty) return const <String, dynamic>{};
    final decoded = jsonDecode(text);
    if (decoded is Map<String, dynamic>) return decoded;
    return <String, dynamic>{'value': decoded};
  }

  static Map<String, dynamic> _extrairJsonRpc(
    String body,
    String contentType,
  ) {
    if (contentType.contains('event-stream') || body.contains('data:')) {
      final linhas = const LineSplitter().convert(body);
      Map<String, dynamic>? ultima;
      for (final linha in linhas) {
        if (!linha.startsWith('data:')) continue;
        final dado = linha.substring(5).trim();
        if (dado.isEmpty) continue;
        final decoded = jsonDecode(dado);
        if (decoded is Map<String, dynamic>) ultima = decoded;
      }
      if (ultima != null) return ultima;
    }
    return jsonDecode(body) as Map<String, dynamic>;
  }
}
