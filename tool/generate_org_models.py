#!/usr/bin/env python3
"""Generate response-only models from the backend OpenAPI (requires PyYAML).

Usage: python3 tool/generate_org_models.py ../Omnisms-backend/docs/openapi-orgs.yaml
Do not use these models to serialize PATCH requests: omitted and null differ.
"""
import sys
import hashlib
import subprocess
from pathlib import Path
import yaml

source = Path(sys.argv[1]).read_bytes()
spec = yaml.safe_load(source)
source_hash = hashlib.sha256(source).hexdigest()
schemas = spec['components']['schemas']
# Only response types; requests with optional nullable fields need an explicit
# absent/null representation and are intentionally excluded.
selected = ['Error', 'Organization', 'InviteResult', 'Contact', 'List',
            'Template', 'ImportResult', 'ImportJob', 'Estimate', 'Campaign',
            'Recipient', 'LedgerEntry', 'Credits', 'Checkout', 'Stats', 'Ack',
            'OrganizationPage', 'ContactPage', 'ListPage', 'TemplatePage',
            'CampaignPage', 'RecipientPage']
rename = {'Error': 'OrgApiError', 'Contact': 'OrgContact', 'List': 'ContactList',
          'Template': 'MessageTemplate', 'Estimate': 'CampaignEstimate',
          'Recipient': 'CampaignRecipient', 'Credits': 'CreditBalance'}
classes = {}

def title(s):
    return s[0].upper() + s[1:]

def typename(schema, name):
    if '$ref' in schema:
        n = schema['$ref'].split('/')[-1]
        return rename.get(n, n)
    t = schema.get('type')
    if t == 'string': return 'String'
    if t == 'integer': return 'int'
    if t == 'number': return 'double'
    if t == 'boolean': return 'bool'
    if t == 'array': return f'List<{typename(schema["items"], name + "Item")}>'
    if t == 'object':
        if 'properties' in schema:
            add_class(name, schema)
            return name
        additional = schema.get('additionalProperties', True)
        if isinstance(additional, dict):
            return f'Map<String, {typename(additional, name + "Value")}>'
        return 'Map<String, dynamic>'
    raise ValueError(f'Unsupported schema {name}: {schema}')

def add_class(name, schema):
    if name in classes: return
    classes[name] = None
    fields = []
    for field, definition in schema.get('properties', {}).items():
        typ = typename(definition, name + title(field))
        nullable = field not in schema.get('required', []) or definition.get('nullable', False)
        fields.append((field, typ, nullable, field in schema.get('required', [])))
    classes[name] = fields

for name in selected: add_class(rename.get(name, name), schemas[name])

def parse(typ, val):
    if typ == 'double': return f'({val} as num).toDouble()'
    if typ in ['String', 'int', 'bool']: return f'{val} as {typ}'
    if typ.startswith('Map<'): return f'Map<String, dynamic>.from({val} as Map)' if typ == 'Map<String, dynamic>' else f'Map<String, String>.from({val} as Map)'
    if typ.startswith('List<'):
        item = typ[5:-1]
        return f'({val} as List).map((item) => {parse(item, "item")}).toList(growable: false)'
    return f'{typ}.fromJson(Map<String, dynamic>.from({val} as Map))'

out = [f'// GENERATED from backend docs/openapi-orgs.yaml, SHA-256: {source_hash}.',
       '// Run tool/generate_org_models.py to regenerate. Response models only.',
       '// Contract availability and operational readiness must be checked separately.', '']
for name, fields in classes.items():
    out.append(f'class {name} {{')
    for field, typ, nullable, _ in fields: out.append(f'  final {typ}{"?" if nullable else ""} {field};')
    out.append(f'  const {name}({{')
    for field, typ, nullable, required in fields: out.append(f'    {"required " if required else ""}this.{field},')
    out.append('  });')
    out.append(f'  factory {name}.fromJson(Map<String, dynamic> json) {{')
    for field, typ, nullable, required in fields:
        if required and nullable:
            out.extend([f"    if (!json.containsKey('{field}')) {{", f"      throw const FormatException('Missing required field: {field}');", "    }"])
    out.append(f'    return {name}(')
    for field, typ, nullable, _ in fields:
        val = f"json['{field}']"
        expr = parse(typ, val)
        if nullable: expr = f'{val} == null ? null : {expr}'
        out.append(f'    {field}: {expr},')
    out.extend(['    );', '  }', '}', ''])
Path('lib/models/organizations/org_api_models.dart').write_text('\n'.join(out), encoding='utf-8')
subprocess.run(['dart', 'format', 'lib/models/organizations/org_api_models.dart'], check=True)
print('Generated', len(classes), 'classes')
