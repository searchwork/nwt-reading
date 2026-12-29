#!/bin/sh
flutter gen-l10n \
  --arb-dir assets/localization \
  --format \
  --no-nullable-getter \
  --output-localization-file app_localizations.dart \
  --output-dir lib/generated/gen_l10n \
  --preferred-supported-locales en \
  --template-arb-file app_en.arb \
  --untranslated-messages-file i18n_untranslated_app.json \
  --use-escaping \
  || { echo "Error generating app l10n"; exit 1; }

flutter gen-l10n \
  --arb-dir assets/localization/locations \
  --format \
  --no-nullable-getter \
  --output-class LocationsLocalizations \
  --output-localization-file locations_localizations.dart \
  --output-dir lib/generated/gen_l10n \
  --preferred-supported-locales en \
  --template-arb-file locations_en.arb \
  --untranslated-messages-file i18n_untranslated_locations.json \
  --use-escaping \
  || { echo "Error generating locations l10n"; exit 1; }
