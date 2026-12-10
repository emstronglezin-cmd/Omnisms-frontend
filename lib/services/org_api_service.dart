import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/organizations/org_api_models.dart';
import 'auth_service.dart';

/// API organisation : lectures et création d'organisation.
///
/// La création n'est jamais relancée automatiquement : une réponse perdue
/// pourrait masquer une écriture réussie. Pas d'envoi ni de paiement ici.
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

  static Map<String, String> _page(int? limit, String? cursor) {
    if (limit != null && (limit < 1 || limit > 100)) {
      throw ArgumentError.value(limit, 'limit', 'doit être entre 1 et 100');
    }
    return {
      if (limit != null) 'limit': '$limit',
      if (cursor != null) 'cursor': cursor,
    };
  }

  static String _id(String id) {
    if (id.isEmpty || id == '.' || id == '..' || id.contains('/')) {
      throw ArgumentError.value(id, 'id', 'identifiant invalide');
    }
    return id;
  }

  static List<String> _org(String orgId, [List<String> suffix = const []]) => [
    'api',
    'orgs',
    _id(orgId),
    ...suffix,
  ];

  Future<OrganizationPage> listOrganizations({
    int? limit,
    String? cursor,
  }) async => OrganizationPage.fromJson(
    await _get(['api', 'orgs'], _page(limit, cursor)),
  );

  Future<Organization> getOrganization(String orgId) async =>
      Organization.fromJson(await _get(_org(orgId), {}));

  Future<ContactPage> listContacts(
    String orgId, {
    int? limit,
    String? cursor,
  }) async => ContactPage.fromJson(
    await _get(_org(orgId, ['contacts']), _page(limit, cursor)),
  );

  Future<OrgContact> getContact(String orgId, String contactId) async =>
      OrgContact.fromJson(
        await _get(_org(orgId, ['contacts', _id(contactId)]), {}),
      );

  Future<ListPage> listLists(
    String orgId, {
    int? limit,
    String? cursor,
  }) async => ListPage.fromJson(
    await _get(_org(orgId, ['lists']), _page(limit, cursor)),
  );

  Future<ContactList> getList(String orgId, String listId) async =>
      ContactList.fromJson(await _get(_org(orgId, ['lists', _id(listId)]), {}));

  Future<ContactPage> listListContacts(
    String orgId,
    String listId, {
    int? limit,
    String? cursor,
  }) async => ContactPage.fromJson(
    await _get(
      _org(orgId, ['lists', _id(listId), 'contacts']),
      _page(limit, cursor),
    ),
  );

  Future<TemplatePage> listTemplates(
    String orgId, {
    int? limit,
    String? cursor,
  }) async => TemplatePage.fromJson(
    await _get(_org(orgId, ['templates']), _page(limit, cursor)),
  );

  Future<MessageTemplate> getTemplate(String orgId, String templateId) async =>
      MessageTemplate.fromJson(
        await _get(_org(orgId, ['templates', _id(templateId)]), {}),
      );

  Future<ImportJob> getImportJob(String orgId, String jobId) async =>
      ImportJob.fromJson(
        await _get(_org(orgId, ['contacts', 'import', _id(jobId)]), {}),
      );

  Future<CampaignPage> listCampaigns(
    String orgId, {
    int? limit,
    String? cursor,
  }) async => CampaignPage.fromJson(
    await _get(_org(orgId, ['campaigns']), _page(limit, cursor)),
  );

  Future<Campaign> getCampaign(String orgId, String campaignId) async =>
      Campaign.fromJson(
        await _get(_org(orgId, ['campaigns', _id(campaignId)]), {}),
      );

  Future<RecipientPage> listRecipients(
    String orgId,
    String campaignId, {
    int? limit,
    String? cursor,
    String? status,
  }) async {
    const allowed = {
      'queued',
      'sent',
      'delivered',
      'failed',
      'skipped_optout',
      'skipped_invalid',
    };
    if (status != null && !allowed.contains(status)) {
      throw ArgumentError.value(status, 'status', 'statut inconnu du contrat');
    }
    return RecipientPage.fromJson(
      await _get(_org(orgId, ['campaigns', _id(campaignId), 'recipients']), {
        ..._page(limit, cursor),
        if (status != null) 'status': status,
      }),
    );
  }

  Future<CreditBalance> getCredits(
    String orgId, {
    int? limit,
    String? cursor,
  }) async => CreditBalance.fromJson(
    await _get(_org(orgId, ['credits']), _page(limit, cursor)),
  );

  Future<Stats> getStats(String orgId, {DateTime? from, DateTime? to}) async =>
      Stats.fromJson(
        await _get(_org(orgId, ['stats']), {
          if (from != null) 'from': from.toUtc().toIso8601String(),
          if (to != null) 'to': to.toUtc().toIso8601String(),
        }),
      );

  /// POST /api/orgs. Aucune relance automatique d'une écriture.
  Future<Organization> createOrganization({
    required String name,
    required String type,
  }) async {
    const types = {
      'school',
      'association',
      'worship',
      'business',
      'ngo',
      'other',
    };
    final cleanName = name.trim();
    if (cleanName.isEmpty || cleanName.length > 200 || !types.contains(type)) {
      throw ArgumentError('Organisation invalide');
    }
    final token = await _token();
    if (token == null || token.isEmpty) {
      throw const OrgApiException('AUTH_REQUIRED');
    }
    final uri = _baseUri.replace(pathSegments: ['api', 'orgs']);
    late http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {...ApiConfig.headers, 'Authorization': 'Bearer $token'},
            body: jsonEncode({'name': cleanName, 'type': type}),
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw const OrgApiException('OUTCOME_UNKNOWN');
    } on http.ClientException {
      throw const OrgApiException('OUTCOME_UNKNOWN');
    }
    if (response.statusCode >= 500) {
      throw OrgApiException('OUTCOME_UNKNOWN', statusCode: response.statusCode);
    }
    if (response.statusCode != 201) {
      throw OrgApiException('HTTP_ERROR', statusCode: response.statusCode);
    }
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      return Organization.fromJson(decoded);
    } catch (_) {
      // 201 signifie que l'écriture a potentiellement abouti même si la
      // réponse n'est pas exploitable. Ne jamais renvoyer automatiquement.
      throw const OrgApiException('OUTCOME_UNKNOWN');
    }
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
