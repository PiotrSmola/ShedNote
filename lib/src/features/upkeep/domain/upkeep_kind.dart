// Kinds of recurring household upkeep. Each kind is a template (default interval in months) and decides the
// icon; "other" is a schedule written from scratch. Stored in the database by its key.

enum UpkeepKind {
  carInspection('car_inspection', 12),
  carInsurance('car_insurance', 12),
  boilerService('boiler_service', 12),
  chimneySweep('chimney_sweep', 12),
  fireExtinguisher('fire_extinguisher', 12),
  smokeDetector('smoke_detector', 12),
  waterFilter('water_filter', 6),
  airConditioning('air_conditioning', 12),
  gutters('gutters', 12),
  other('other', null);

  const UpkeepKind(this.key, this.defaultInterval);

  final String key;
  final int? defaultInterval;

  static List<UpkeepKind> get templates => values.where((kind) => kind != other).toList();

  static UpkeepKind fromKey(String? key) => values.firstWhere((kind) => kind.key == key, orElse: () => other);
}
