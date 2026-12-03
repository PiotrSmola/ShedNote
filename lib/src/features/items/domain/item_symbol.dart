// Symbols an item can show instead of a photo, grouped for the picker. Stored by name in `items.icon`.

enum ItemSymbolGroup { tools, garden, leisure, home }

enum ItemSymbol {
  handTools(ItemSymbolGroup.tools),
  hammer(ItemSymbolGroup.tools),
  saw(ItemSymbolGroup.tools),
  wrench(ItemSymbolGroup.tools),
  construction(ItemSymbolGroup.tools),
  measuring(ItemSymbolGroup.tools),
  paint(ItemSymbolGroup.tools),
  brushes(ItemSymbolGroup.tools),
  plumbing(ItemSymbolGroup.tools),
  electrical(ItemSymbolGroup.tools),
  cables(ItemSymbolGroup.tools),
  extensionCord(ItemSymbolGroup.tools),
  batteries(ItemSymbolGroup.tools),
  flashlight(ItemSymbolGroup.tools),
  ladder(ItemSymbolGroup.tools),
  smallParts(ItemSymbolGroup.tools),
  safetyGear(ItemSymbolGroup.tools),
  garden(ItemSymbolGroup.garden),
  lawn(ItemSymbolGroup.garden),
  plants(ItemSymbolGroup.garden),
  seeds(ItemSymbolGroup.garden),
  watering(ItemSymbolGroup.garden),
  gardenMachines(ItemSymbolGroup.garden),
  grill(ItemSymbolGroup.garden),
  firewood(ItemSymbolGroup.garden),
  winter(ItemSymbolGroup.garden),
  car(ItemSymbolGroup.leisure),
  tyres(ItemSymbolGroup.leisure),
  bike(ItemSymbolGroup.leisure),
  camping(ItemSymbolGroup.leisure),
  hiking(ItemSymbolGroup.leisure),
  sports(ItemSymbolGroup.leisure),
  waterSports(ItemSymbolGroup.leisure),
  luggage(ItemSymbolGroup.leisure),
  toys(ItemSymbolGroup.leisure),
  pets(ItemSymbolGroup.leisure),
  kitchen(ItemSymbolGroup.home),
  appliances(ItemSymbolGroup.home),
  cleaning(ItemSymbolGroup.home),
  laundry(ItemSymbolGroup.home),
  furniture(ItemSymbolGroup.home),
  lighting(ItemSymbolGroup.home),
  electronics(ItemSymbolGroup.home),
  camera(ItemSymbolGroup.home),
  books(ItemSymbolGroup.home),
  music(ItemSymbolGroup.home),
  decorations(ItemSymbolGroup.home),
  christmas(ItemSymbolGroup.home),
  documents(ItemSymbolGroup.home),
  firstAid(ItemSymbolGroup.home),
  keys(ItemSymbolGroup.home),
  box(ItemSymbolGroup.home);

  const ItemSymbol(this.group);

  final ItemSymbolGroup group;

  static ItemSymbol? fromKey(String? key) => key == null ? null : values.asNameMap()[key];
}
