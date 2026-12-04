// Icons and localised names of upkeep kinds, plus the localised text for a repeat interval.

import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../domain/upkeep_kind.dart';

IconData iconForKind(UpkeepKind kind) => switch (kind) {
  UpkeepKind.carInspection => Icons.directions_car_outlined,
  UpkeepKind.carInsurance => Icons.verified_user_outlined,
  UpkeepKind.boilerService => Icons.local_fire_department_outlined,
  UpkeepKind.chimneySweep => Icons.roofing_outlined,
  UpkeepKind.fireExtinguisher => Icons.fire_extinguisher_outlined,
  UpkeepKind.smokeDetector => Icons.sensors_outlined,
  UpkeepKind.waterFilter => Icons.water_drop_outlined,
  UpkeepKind.airConditioning => Icons.ac_unit_outlined,
  UpkeepKind.gutters => Icons.home_outlined,
  UpkeepKind.other => Icons.event_repeat_outlined,
};

String kindLabel(AppLocalizations l10n, UpkeepKind kind) => switch (kind) {
  UpkeepKind.carInspection => l10n.upkeepKindCarInspection,
  UpkeepKind.carInsurance => l10n.upkeepKindCarInsurance,
  UpkeepKind.boilerService => l10n.upkeepKindBoilerService,
  UpkeepKind.chimneySweep => l10n.upkeepKindChimneySweep,
  UpkeepKind.fireExtinguisher => l10n.upkeepKindFireExtinguisher,
  UpkeepKind.smokeDetector => l10n.upkeepKindSmokeDetector,
  UpkeepKind.waterFilter => l10n.upkeepKindWaterFilter,
  UpkeepKind.airConditioning => l10n.upkeepKindAirConditioning,
  UpkeepKind.gutters => l10n.upkeepKindGutters,
  UpkeepKind.other => l10n.upkeepKindOther,
};

String intervalLabel(AppLocalizations l10n, int? months) =>
    months == null ? l10n.upkeepIntervalNone : l10n.upkeepIntervalMonths(months);
