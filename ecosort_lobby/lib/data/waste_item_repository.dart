import '../models/waste_item.dart';

abstract interface class WasteItemRepository {
  List<WasteItemDefinition> all();
  List<WasteItemDefinition> resolve(List<String> ids);
}

final class LocalWasteItemRepository implements WasteItemRepository {
  const LocalWasteItemRepository(this.items);

  final List<WasteItemDefinition> items;

  @override
  List<WasteItemDefinition> all() =>
      items.where((item) => item.enabled).toList();

  @override
  List<WasteItemDefinition> resolve(List<String> ids) {
    final byId = {for (final item in items) if (item.enabled) item.id: item};
    return [
      for (final id in ids.toSet())
        ?byId[id],
    ];
  }
}
