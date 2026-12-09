/// Subscription expiry helpers — mirrors desktop `expiry.ts`.

enum ExpiryKind { none, expired, today, days }

enum ExpiryTone { muted, ok, warn, bad }

class ExpiryInfo {
  const ExpiryInfo({
    required this.kind,
    required this.tone,
    this.days,
    this.date,
  });

  final ExpiryKind kind;
  final ExpiryTone tone;
  final int? days;
  final DateTime? date;
}

class ExpiryText {
  const ExpiryText({required this.headline, this.detail = ''});
  final String headline;
  final String detail;
}

const _lifetimeYear = 2099;
const _warnDays = 7;

ExpiryInfo describeExpiry(String? expiresAt, [DateTime? now]) {
  final clock = now ?? DateTime.now();
  const none = ExpiryInfo(kind: ExpiryKind.none, tone: ExpiryTone.muted);
  if (expiresAt == null || expiresAt.trim().isEmpty) return none;
  final date = DateTime.tryParse(expiresAt.trim());
  if (date == null) return none;
  if (date.toUtc().year >= _lifetimeYear) return none;
  if (!date.isAfter(clock)) {
    return ExpiryInfo(
      kind: ExpiryKind.expired,
      tone: ExpiryTone.bad,
      days: -1,
      date: date,
    );
  }
  final days = date.difference(clock).inDays;
  if (days == 0) {
    return ExpiryInfo(
      kind: ExpiryKind.today,
      tone: ExpiryTone.warn,
      days: 0,
      date: date,
    );
  }
  return ExpiryInfo(
    kind: ExpiryKind.days,
    tone: days < _warnDays ? ExpiryTone.warn : ExpiryTone.ok,
    days: days,
    date: date,
  );
}

ExpiryText formatExpiry(
  ExpiryInfo info, {
  required String Function(String key, {Map<String, String>? params}) t,
  required String localeTag,
}) {
  final dateText = info.date == null
      ? ''
      : _formatMediumDate(info.date!, localeTag);
  switch (info.kind) {
    case ExpiryKind.none:
      return ExpiryText(headline: t('subscriptionNoExpiry'));
    case ExpiryKind.expired:
      return ExpiryText(
        headline: t('subscriptionExpired'),
        detail: t('subscriptionExpiredOn', params: {'date': dateText}),
      );
    case ExpiryKind.today:
      return ExpiryText(
        headline: t('subscriptionExpiresToday'),
        detail: t('subscriptionExpiresOn', params: {'date': dateText}),
      );
    case ExpiryKind.days:
      final headline = info.days == 1
          ? t('subscriptionDayLeft')
          : t('subscriptionDaysLeft', params: {'n': '${info.days}'});
      return ExpiryText(
        headline: headline,
        detail: t('subscriptionExpiresOn', params: {'date': dateText}),
      );
  }
}

String localeTagFor(String languageCode) {
  switch (languageCode) {
    case 'zh':
      return 'zh-CN';
    case 'fr':
      return 'fr-FR';
    default:
      return 'en-US';
  }
}

String _formatMediumDate(DateTime date, String localeTag) {
  // Lean formatting without intl DateFormat codegen.
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  if (localeTag.startsWith('zh')) return '$y-$m-$d';
  if (localeTag.startsWith('fr')) return '$d/$m/$y';
  return '$m/$d/$y';
}
