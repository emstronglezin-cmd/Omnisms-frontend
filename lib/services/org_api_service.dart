import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/organizations/org_api_models.dart';
import 'auth_service.dart';

/// Lectures prévues par le contrat cible, non reliées à l'interface.
///
/// Les routes ne sont pas montées en production. Pas de création, d'envoi ou
/// de paiement ici tant que le backend et leur sûreté ne sont pas validés.
/// Il n'existe pas de classe ApiService commune dans ce dépôt : on réemploie
/// donc AuthService et ApiConfig, comme les autres services de l'application.
class OrgApiService {
  OrgApiService({
    http.Client? client,
    Future<String?> Function()? token,
    Uri? baseUri,
    Duration? timeout,
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null,
       _token = token ?? AuthService().getToken,
       _baseUri = baseUri ?? Uri.parse(ApiConfig.baseUrl),
       _timeout = timeout ?? ApiConfig.backendProbeTimeout;

  final http.Client _client;
  final bool _ownsClient;
  final Future<String?> Function() _token;
  final Uri _baseUri;
  final Duration _timeout;

  /// GET /api/orgs : une page, le curseur est conservé tel quel.
  Future<OrganizationPage> listOrganizations({
    int? limit,
    String? cursor,
  }) async {
    if (limit != null && (limit < 1 || limit > 100)) {
      throw ArgumentError.value(limit, 'limit', 'doit être entre 1 et 100');
    }
    final json = await _get(
      ['api', 'orgs'],
      {
        if (limit != null) 'limit': '$limit',
        if (cursor != null) 'cursor': cursor,
      },
    );
    return OrganizationPage.fromJson(json);
  }

  /// GET /api/orgs/{orgId}. Ne suppose aucun rôle ni accès.
  Future<Organization> getOrganization(String orgId) async {
    if (orgId.isEmpty || orgId == '.' || orgId == '..' || orgId.contains('/')) {
      throw ArgumentError.value(orgId, 'orgId', 'identifiant invalide');
    }
    return Organization.fromJson(await _get(['api', 'orgs', orgId], {}));
  }

  Future<Map<String, dynamic>> _get(
    List<String> path,
    Map<String, String> query,
  ) async {
    final token = await _token();
    if (token == null || token.isEmpty) {
      throw const OrgApiException('AUTH_REQUIRED');
    }
    final uri = _baseUri.replace(
      pathSegments: path,
      queryParameters: query.isEmpty ? null : query,
    );
    http.Response? response;
    // Relance uniquement les lectures en cas de démarrage à froid ou réseau.
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        response = await _client
            .get(
              uri,
              headers: {...ApiConfig.headers, 'Authorization': 'Bearer $token'},
            )
            .timeout(_timeout);
        if (attempt == 0 && [502, 503, 504].contains(response.statusCode)) {
          continue;
        }
        break;
      } on TimeoutException {
        if (attempt == 1) throw const OrgApiException('NETWORK_UNAVAILABLE');
      } on http.ClientException {
        if (attempt == 1) throw const OrgApiException('NETWORK_UNAVAILABLE');
      }
    }
    if (response == null) throw const OrgApiException('NETWORK_UNAVAILABLE');
    if (response.statusCode != 200) {
      throw OrgApiException('HTTP_ERROR', statusCode: response.statusCode);
    }
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      return decoded;
    } on FormatException {
      throw const OrgApiException('INVALID_RESPONSE');
    }
  }

  void dispose() {
    if (_ownsClient) _client.close();
  }
}

class OrgApiException implements Exception {
  const OrgApiException(this.code, {this.statusCode});

  final String code;
  final int? statusCode;

  @override
  String toString() =>
      'OrgApiException($code${statusCode == null ? '' : ', HTTP $statusCode'})';
}
