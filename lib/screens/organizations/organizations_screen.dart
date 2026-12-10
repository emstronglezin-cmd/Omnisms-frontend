import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/organization_strings.dart';
import '../../providers/organization_provider.dart';
import '../../services/org_api_service.dart';

/// Point d'entrée indépendant : ne remplace pas la navigation personnelle.
class OrganizationsScreen extends StatelessWidget {
  const OrganizationsScreen({super.key, this.api, this.locale});
  final OrgApiService? api;
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    final selectedLocale = locale ?? View.of(context).platformDispatcher.locale;
    return ChangeNotifierProvider(
      create: (_) => OrganizationProvider(api ?? OrgApiService())..refresh(),
      child: _OrganizationsPage(locale: selectedLocale),
    );
  }
}

class _OrganizationsPage extends StatelessWidget {
  const _OrganizationsPage({required this.locale});
  final Locale locale;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<OrganizationProvider>();
    final strings = OrganizationStrings(locale);
    return Scaffold(
      appBar: AppBar(title: Text(strings.title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(strings.pending),
              const SizedBox(height: 16),
              if (state.creationUncertain) ...[
                Text(
                  strings.uncertain,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                if (state.checkedAfterUncertain)
                  TextButton(
                    onPressed: state.acknowledgeUncertain,
                    child: Text(strings.checked),
                  ),
                const SizedBox(height: 12),
              ],
              if (state.error != null && !state.creationUncertain)
                Text(
                  state.error!.code == 'AUTH_REQUIRED' ||
                          state.error!.statusCode == 401
                      ? strings.sessionError
                      : strings.genericError,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed:
                          state.loading ||
                              state.creating ||
                              state.creationUncertain
                          ? null
                          : () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ChangeNotifierProvider.value(
                                  value: state,
                                  child: _CreateOrganizationPage(
                                    locale: locale,
                                  ),
                                ),
                              ),
                            ),
                      icon: const Icon(Icons.add),
                      label: Text(strings.create),
                    ),
                  ),
                  IconButton(
                    tooltip: strings.refresh,
                    onPressed: state.loading || state.creating
                        ? null
                        : () => state.refresh(),
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              if (state.loading) const LinearProgressIndicator(),
              if (!state.loading &&
                  state.error == null &&
                  state.organizations.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(strings.empty),
                ),
              for (final org in state.organizations)
                ListTile(
                  leading: const Icon(Icons.business_outlined),
                  title: Text(org.name),
                  subtitle: Text(strings.labelForType(org.type)),
                ),
              if (state.nextCursor != null)
                TextButton(
                  onPressed: state.loading
                      ? null
                      : () => state.refresh(more: true),
                  child: Text(strings.more),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreateOrganizationPage extends StatefulWidget {
  const _CreateOrganizationPage({required this.locale});
  final Locale locale;
  @override
  State<_CreateOrganizationPage> createState() =>
      _CreateOrganizationPageState();
}

class _CreateOrganizationPageState extends State<_CreateOrganizationPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  String _type = 'school';
  static const _types = [
    'school',
    'association',
    'worship',
    'business',
    'ngo',
    'other',
  ];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<OrganizationProvider>();
    final strings = OrganizationStrings(widget.locale);
    return Scaffold(
      appBar: AppBar(title: Text(strings.create)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextFormField(
                  controller: _name,
                  enabled: !state.creating && !state.creationUncertain,
                  maxLength: 200,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: strings.name),
                  validator: (v) =>
                      v == null || v.trim().isEmpty || v.trim().length > 200
                      ? strings.requiredName
                      : null,
                ),
                DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration: InputDecoration(labelText: strings.type),
                  items: [
                    for (final type in _types)
                      DropdownMenuItem(
                        value: type,
                        child: Text(strings.labelForType(type)),
                      ),
                  ],
                  onChanged: state.creating || state.creationUncertain
                      ? null
                      : (v) => setState(() => _type = v ?? _type),
                ),
                const SizedBox(height: 24),
                if (state.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      state.creationUncertain
                          ? strings.uncertain
                          : state.error!.code == 'AUTH_REQUIRED' ||
                                state.error!.statusCode == 401
                          ? strings.sessionError
                          : strings.genericError,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                FilledButton(
                  onPressed: state.creating || state.creationUncertain
                      ? null
                      : () async {
                          if (!_form.currentState!.validate()) return;
                          final success = await state.create(
                            name: _name.text,
                            type: _type,
                          );
                          if (success && context.mounted) {
                            Navigator.of(context).pop();
                          }
                        },
                  child: state.creating
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(strings.save),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
