// GENERATED from backend docs/openapi-orgs.yaml, SHA-256: f3c3b84487dd2aae4ddec02647b6e32391f68afbab415535a765de746785e253.
// Run tool/generate_org_models.py to regenerate. Response models only.
// Contract availability and operational readiness must be checked separately.

class OrgApiError {
  final String code;
  final String message;
  final Map<String, dynamic>? details;
  const OrgApiError({required this.code, required this.message, this.details});
  factory OrgApiError.fromJson(Map<String, dynamic> json) {
    return OrgApiError(
      code: json['code'] as String,
      message: json['message'] as String,
      details: json['details'] == null
          ? null
          : Map<String, dynamic>.from(json['details'] as Map),
    );
  }
}

class Organization {
  final String id;
  final String name;
  final String type;
  final String ownerUid;
  final String createdAt;
  final String plan;
  final OrganizationSettings settings;
  final Map<String, dynamic>? stats;
  const Organization({
    required this.id,
    required this.name,
    required this.type,
    required this.ownerUid,
    required this.createdAt,
    required this.plan,
    required this.settings,
    this.stats,
  });
  factory Organization.fromJson(Map<String, dynamic> json) {
    return Organization(
      id: json['id'] as String,
      name: json['name'] as String,
      type: json['type'] as String,
      ownerUid: json['ownerUid'] as String,
      createdAt: json['createdAt'] as String,
      plan: json['plan'] as String,
      settings: OrganizationSettings.fromJson(
        Map<String, dynamic>.from(json['settings'] as Map),
      ),
      stats: json['stats'] == null
          ? null
          : Map<String, dynamic>.from(json['stats'] as Map),
    );
  }
}

class OrganizationSettings {
  final String? senderName;
  final String? defaultChannelPolicy;
  final String? timezone;
  const OrganizationSettings({
    this.senderName,
    this.defaultChannelPolicy,
    this.timezone,
  });
  factory OrganizationSettings.fromJson(Map<String, dynamic> json) {
    return OrganizationSettings(
      senderName: json['senderName'] == null
          ? null
          : json['senderName'] as String,
      defaultChannelPolicy: json['defaultChannelPolicy'] == null
          ? null
          : json['defaultChannelPolicy'] as String,
      timezone: json['timezone'] == null ? null : json['timezone'] as String,
    );
  }
}

class InviteResult {
  final String status;
  final String? uid;
  const InviteResult({required this.status, this.uid});
  factory InviteResult.fromJson(Map<String, dynamic> json) {
    return InviteResult(
      status: json['status'] as String,
      uid: json['uid'] == null ? null : json['uid'] as String,
    );
  }
}

class OrgContact {
  final String id;
  final String displayName;
  final String phoneE164;
  final List<String> tags;
  final Map<String, String> customFields;
  final bool optedOut;
  final String? optedOutAt;
  final String source;
  final String? linkedUserUid;
  const OrgContact({
    required this.id,
    required this.displayName,
    required this.phoneE164,
    required this.tags,
    required this.customFields,
    required this.optedOut,
    this.optedOutAt,
    required this.source,
    this.linkedUserUid,
  });
  factory OrgContact.fromJson(Map<String, dynamic> json) {
    return OrgContact(
      id: json['id'] as String,
      displayName: json['displayName'] as String,
      phoneE164: json['phoneE164'] as String,
      tags: (json['tags'] as List)
          .map((item) => item as String)
          .toList(growable: false),
      customFields: Map<String, String>.from(json['customFields'] as Map),
      optedOut: json['optedOut'] as bool,
      optedOutAt: json['optedOutAt'] == null
          ? null
          : json['optedOutAt'] as String,
      source: json['source'] as String,
      linkedUserUid: json['linkedUserUid'] == null
          ? null
          : json['linkedUserUid'] as String,
    );
  }
}

class ContactList {
  final String id;
  final String name;
  final String? description;
  final List<String>? contactIds;
  final List<String>? tagFilter;
  final int count;
  const ContactList({
    required this.id,
    required this.name,
    this.description,
    this.contactIds,
    this.tagFilter,
    required this.count,
  });
  factory ContactList.fromJson(Map<String, dynamic> json) {
    return ContactList(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] == null
          ? null
          : json['description'] as String,
      contactIds: json['contactIds'] == null
          ? null
          : (json['contactIds'] as List)
                .map((item) => item as String)
                .toList(growable: false),
      tagFilter: json['tagFilter'] == null
          ? null
          : (json['tagFilter'] as List)
                .map((item) => item as String)
                .toList(growable: false),
      count: json['count'] as int,
    );
  }
}

class MessageTemplate {
  final String id;
  final String name;
  final String body;
  const MessageTemplate({
    required this.id,
    required this.name,
    required this.body,
  });
  factory MessageTemplate.fromJson(Map<String, dynamic> json) {
    return MessageTemplate(
      id: json['id'] as String,
      name: json['name'] as String,
      body: json['body'] as String,
    );
  }
}

class ImportResult {
  final int imported;
  final int duplicates;
  final List<ImportResultInvalidItem> invalid;
  const ImportResult({
    required this.imported,
    required this.duplicates,
    required this.invalid,
  });
  factory ImportResult.fromJson(Map<String, dynamic> json) {
    return ImportResult(
      imported: json['imported'] as int,
      duplicates: json['duplicates'] as int,
      invalid: (json['invalid'] as List)
          .map(
            (item) => ImportResultInvalidItem.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(growable: false),
    );
  }
}

class ImportResultInvalidItem {
  final int row;
  final String reason;
  const ImportResultInvalidItem({required this.row, required this.reason});
  factory ImportResultInvalidItem.fromJson(Map<String, dynamic> json) {
    return ImportResultInvalidItem(
      row: json['row'] as int,
      reason: json['reason'] as String,
    );
  }
}

class ImportJob {
  final String jobId;
  final String status;
  final ImportResult? result;
  const ImportJob({required this.jobId, required this.status, this.result});
  factory ImportJob.fromJson(Map<String, dynamic> json) {
    return ImportJob(
      jobId: json['jobId'] as String,
      status: json['status'] as String,
      result: json['result'] == null
          ? null
          : ImportResult.fromJson(
              Map<String, dynamic>.from(json['result'] as Map),
            ),
    );
  }
}

class CampaignEstimate {
  final int uniqueRecipients;
  final int optedOut;
  final List<CampaignEstimateSegmentDistributionItem> segmentDistribution;
  final int worstCaseCredits;
  final int probableCredits;
  const CampaignEstimate({
    required this.uniqueRecipients,
    required this.optedOut,
    required this.segmentDistribution,
    required this.worstCaseCredits,
    required this.probableCredits,
  });
  factory CampaignEstimate.fromJson(Map<String, dynamic> json) {
    return CampaignEstimate(
      uniqueRecipients: json['uniqueRecipients'] as int,
      optedOut: json['optedOut'] as int,
      segmentDistribution: (json['segmentDistribution'] as List)
          .map(
            (item) => CampaignEstimateSegmentDistributionItem.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(growable: false),
      worstCaseCredits: json['worstCaseCredits'] as int,
      probableCredits: json['probableCredits'] as int,
    );
  }
}

class CampaignEstimateSegmentDistributionItem {
  final String encoding;
  final int segments;
  final int recipients;
  const CampaignEstimateSegmentDistributionItem({
    required this.encoding,
    required this.segments,
    required this.recipients,
  });
  factory CampaignEstimateSegmentDistributionItem.fromJson(
    Map<String, dynamic> json,
  ) {
    return CampaignEstimateSegmentDistributionItem(
      encoding: json['encoding'] as String,
      segments: json['segments'] as int,
      recipients: json['recipients'] as int,
    );
  }
}

class Campaign {
  final String id;
  final String title;
  final String body;
  final List<String> listIds;
  final String channelPolicy;
  final String? scheduledAt;
  final String status;
  final CampaignCounts counts;
  final int estimatedCredits;
  final int consumedCredits;
  final String createdBy;
  final String? createdAt;
  const Campaign({
    required this.id,
    required this.title,
    required this.body,
    required this.listIds,
    required this.channelPolicy,
    this.scheduledAt,
    required this.status,
    required this.counts,
    required this.estimatedCredits,
    required this.consumedCredits,
    required this.createdBy,
    this.createdAt,
  });
  factory Campaign.fromJson(Map<String, dynamic> json) {
    return Campaign(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      listIds: (json['listIds'] as List)
          .map((item) => item as String)
          .toList(growable: false),
      channelPolicy: json['channelPolicy'] as String,
      scheduledAt: json['scheduledAt'] == null
          ? null
          : json['scheduledAt'] as String,
      status: json['status'] as String,
      counts: CampaignCounts.fromJson(
        Map<String, dynamic>.from(json['counts'] as Map),
      ),
      estimatedCredits: json['estimatedCredits'] as int,
      consumedCredits: json['consumedCredits'] as int,
      createdBy: json['createdBy'] as String,
      createdAt: json['createdAt'] == null ? null : json['createdAt'] as String,
    );
  }
}

class CampaignCounts {
  final int? total;
  final int? queued;
  final int? sentApp;
  final int? sentSms;
  final int? delivered;
  final int? failed;
  final int? optedOut;
  const CampaignCounts({
    this.total,
    this.queued,
    this.sentApp,
    this.sentSms,
    this.delivered,
    this.failed,
    this.optedOut,
  });
  factory CampaignCounts.fromJson(Map<String, dynamic> json) {
    return CampaignCounts(
      total: json['total'] == null ? null : json['total'] as int,
      queued: json['queued'] == null ? null : json['queued'] as int,
      sentApp: json['sentApp'] == null ? null : json['sentApp'] as int,
      sentSms: json['sentSms'] == null ? null : json['sentSms'] as int,
      delivered: json['delivered'] == null ? null : json['delivered'] as int,
      failed: json['failed'] == null ? null : json['failed'] as int,
      optedOut: json['optedOut'] == null ? null : json['optedOut'] as int,
    );
  }
}

class CampaignRecipient {
  final String contactId;
  final String? channelUsed;
  final String status;
  final String? providerMessageId;
  final String? error;
  final String? createdAt;
  final String? updatedAt;
  const CampaignRecipient({
    required this.contactId,
    this.channelUsed,
    required this.status,
    this.providerMessageId,
    this.error,
    this.createdAt,
    this.updatedAt,
  });
  factory CampaignRecipient.fromJson(Map<String, dynamic> json) {
    return CampaignRecipient(
      contactId: json['contactId'] as String,
      channelUsed: json['channelUsed'] == null
          ? null
          : json['channelUsed'] as String,
      status: json['status'] as String,
      providerMessageId: json['providerMessageId'] == null
          ? null
          : json['providerMessageId'] as String,
      error: json['error'] == null ? null : json['error'] as String,
      createdAt: json['createdAt'] == null ? null : json['createdAt'] as String,
      updatedAt: json['updatedAt'] == null ? null : json['updatedAt'] as String,
    );
  }
}

class LedgerEntry {
  final String id;
  final String ownerType;
  final String ownerId;
  final String type;
  final int amount;
  final String createdAt;
  const LedgerEntry({
    required this.id,
    required this.ownerType,
    required this.ownerId,
    required this.type,
    required this.amount,
    required this.createdAt,
  });
  factory LedgerEntry.fromJson(Map<String, dynamic> json) {
    return LedgerEntry(
      id: json['id'] as String,
      ownerType: json['ownerType'] as String,
      ownerId: json['ownerId'] as String,
      type: json['type'] as String,
      amount: json['amount'] as int,
      createdAt: json['createdAt'] as String,
    );
  }
}

class CreditBalance {
  final int balance;
  final int reserved;
  final List<LedgerEntry> history;
  final String? nextCursor;
  const CreditBalance({
    required this.balance,
    required this.reserved,
    required this.history,
    required this.nextCursor,
  });
  factory CreditBalance.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('nextCursor')) {
      throw const FormatException('Missing required field: nextCursor');
    }
    return CreditBalance(
      balance: json['balance'] as int,
      reserved: json['reserved'] as int,
      history: (json['history'] as List)
          .map(
            (item) =>
                LedgerEntry.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false),
      nextCursor: json['nextCursor'] == null
          ? null
          : json['nextCursor'] as String,
    );
  }
}

class Checkout {
  final String checkoutId;
  final String checkoutUrl;
  final String packId;
  final int credits;
  final int amount;
  final String currency;
  const Checkout({
    required this.checkoutId,
    required this.checkoutUrl,
    required this.packId,
    required this.credits,
    required this.amount,
    required this.currency,
  });
  factory Checkout.fromJson(Map<String, dynamic> json) {
    return Checkout(
      checkoutId: json['checkoutId'] as String,
      checkoutUrl: json['checkoutUrl'] as String,
      packId: json['packId'] as String,
      credits: json['credits'] as int,
      amount: json['amount'] as int,
      currency: json['currency'] as String,
    );
  }
}

class Stats {
  final String from;
  final String to;
  final int campaignsSent;
  final int sentApp;
  final int sentSms;
  final int delivered;
  final double deliveryRate;
  final int creditsConsumed;
  final List<StatsTopListsItem> topLists;
  const Stats({
    required this.from,
    required this.to,
    required this.campaignsSent,
    required this.sentApp,
    required this.sentSms,
    required this.delivered,
    required this.deliveryRate,
    required this.creditsConsumed,
    required this.topLists,
  });
  factory Stats.fromJson(Map<String, dynamic> json) {
    return Stats(
      from: json['from'] as String,
      to: json['to'] as String,
      campaignsSent: json['campaignsSent'] as int,
      sentApp: json['sentApp'] as int,
      sentSms: json['sentSms'] as int,
      delivered: json['delivered'] as int,
      deliveryRate: (json['deliveryRate'] as num).toDouble(),
      creditsConsumed: json['creditsConsumed'] as int,
      topLists: (json['topLists'] as List)
          .map(
            (item) => StatsTopListsItem.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(growable: false),
    );
  }
}

class StatsTopListsItem {
  final String listId;
  final int count;
  const StatsTopListsItem({required this.listId, required this.count});
  factory StatsTopListsItem.fromJson(Map<String, dynamic> json) {
    return StatsTopListsItem(
      listId: json['listId'] as String,
      count: json['count'] as int,
    );
  }
}

class Ack {
  final bool ok;
  const Ack({required this.ok});
  factory Ack.fromJson(Map<String, dynamic> json) {
    return Ack(ok: json['ok'] as bool);
  }
}

class OrganizationPage {
  final List<Organization> items;
  final String? nextCursor;
  const OrganizationPage({required this.items, required this.nextCursor});
  factory OrganizationPage.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('nextCursor')) {
      throw const FormatException('Missing required field: nextCursor');
    }
    return OrganizationPage(
      items: (json['items'] as List)
          .map(
            (item) =>
                Organization.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false),
      nextCursor: json['nextCursor'] == null
          ? null
          : json['nextCursor'] as String,
    );
  }
}

class ContactPage {
  final List<OrgContact> items;
  final String? nextCursor;
  const ContactPage({required this.items, required this.nextCursor});
  factory ContactPage.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('nextCursor')) {
      throw const FormatException('Missing required field: nextCursor');
    }
    return ContactPage(
      items: (json['items'] as List)
          .map(
            (item) =>
                OrgContact.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false),
      nextCursor: json['nextCursor'] == null
          ? null
          : json['nextCursor'] as String,
    );
  }
}

class ListPage {
  final List<ContactList> items;
  final String? nextCursor;
  const ListPage({required this.items, required this.nextCursor});
  factory ListPage.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('nextCursor')) {
      throw const FormatException('Missing required field: nextCursor');
    }
    return ListPage(
      items: (json['items'] as List)
          .map(
            (item) =>
                ContactList.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false),
      nextCursor: json['nextCursor'] == null
          ? null
          : json['nextCursor'] as String,
    );
  }
}

class TemplatePage {
  final List<MessageTemplate> items;
  final String? nextCursor;
  const TemplatePage({required this.items, required this.nextCursor});
  factory TemplatePage.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('nextCursor')) {
      throw const FormatException('Missing required field: nextCursor');
    }
    return TemplatePage(
      items: (json['items'] as List)
          .map(
            (item) => MessageTemplate.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(growable: false),
      nextCursor: json['nextCursor'] == null
          ? null
          : json['nextCursor'] as String,
    );
  }
}

class CampaignPage {
  final List<Campaign> items;
  final String? nextCursor;
  const CampaignPage({required this.items, required this.nextCursor});
  factory CampaignPage.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('nextCursor')) {
      throw const FormatException('Missing required field: nextCursor');
    }
    return CampaignPage(
      items: (json['items'] as List)
          .map(
            (item) => Campaign.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList(growable: false),
      nextCursor: json['nextCursor'] == null
          ? null
          : json['nextCursor'] as String,
    );
  }
}

class RecipientPage {
  final List<CampaignRecipient> items;
  final String? nextCursor;
  const RecipientPage({required this.items, required this.nextCursor});
  factory RecipientPage.fromJson(Map<String, dynamic> json) {
    if (!json.containsKey('nextCursor')) {
      throw const FormatException('Missing required field: nextCursor');
    }
    return RecipientPage(
      items: (json['items'] as List)
          .map(
            (item) => CampaignRecipient.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(growable: false),
      nextCursor: json['nextCursor'] == null
          ? null
          : json['nextCursor'] as String,
    );
  }
}
