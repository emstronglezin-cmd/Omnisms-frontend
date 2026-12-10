import 'package:flutter/foundation.dart';

import '../models/organizations/org_api_models.dart';
import '../services/org_api_service.dart';

/// État local à la session d'écran : ne modifie pas l'espace personnel.
class OrganizationProvider extends ChangeNotifier {
  OrganizationProvider(this._api);

  final OrgApiService _api;
  final List<Organization> _organizations = [];
  List<Organization> get organizations => List.unmodifiable(_organizations);
  String? nextCursor;
  bool loading = false;
  bool creating = false;
  bool creationUncertain = false;
  bool checkedAfterUncertain = false;
  OrgApiException? error;
  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> refresh({bool more = false}) async {
    if (loading || creating || (more && nextCursor == null)) return;
    loading = true;
    if (creationUncertain && !more) checkedAfterUncertain = false;
    error = null;
    _notify();
    try {
      final page = await _api.listOrganizations(
        cursor: more ? nextCursor : null,
      );
      if (_disposed) return;
      if (!more) _organizations.clear();
      final existing = _organizations.map((e) => e.id).toSet();
      _organizations.addAll(page.items.where((org) => existing.add(org.id)));
      nextCursor = page.nextCursor;
      if (creationUncertain && page.nextCursor == null) {
        checkedAfterUncertain = true;
      }
    } on OrgApiException catch (e) {
      error = e;
    } catch (_) {
      error = const OrgApiException('INVALID_RESPONSE');
    } finally {
      loading = false;
      _notify();
    }
  }

  /// Après une réponse perdue, l'utilisateur doit relire la liste et confirmer
  /// explicitement avant de pouvoir faire une nouvelle tentative.
  void acknowledgeUncertain() {
    if (creationUncertain && checkedAfterUncertain) {
      creationUncertain = false;
      checkedAfterUncertain = false;
      error = null;
      _notify();
    }
  }

  Future<bool> create({required String name, required String type}) async {
    if (loading || creating || creationUncertain) return false;
    creating = true;
    error = null;
    _notify();
    try {
      final org = await _api.createOrganization(name: name, type: type);
      if (_disposed) return false;
      _organizations.removeWhere((item) => item.id == org.id);
      _organizations.insert(0, org);
      return true;
    } on OrgApiException catch (e) {
      error = e;
      if (e.code == 'OUTCOME_UNKNOWN') {
        creationUncertain = true;
        checkedAfterUncertain = false;
      }
      return false;
    } catch (_) {
      error = const OrgApiException('INVALID_INPUT');
      return false;
    } finally {
      creating = false;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _api.dispose();
    super.dispose();
  }
}
