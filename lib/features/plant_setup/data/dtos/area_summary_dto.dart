class AreaSummaryDto {
  const AreaSummaryDto({required this.areaId, required this.name});

  factory AreaSummaryDto.fromJson(Map<String, dynamic> json) {
    final areaId = json['areaId'];
    final name = json['name'];
    if (areaId is! String ||
        areaId.isEmpty ||
        name is! String ||
        name.isEmpty) {
      throw const FormatException('Unexpected area');
    }
    return AreaSummaryDto(areaId: areaId, name: name);
  }

  final String areaId;
  final String name;
}

class AreaSummaryListDto {
  const AreaSummaryListDto({required this.items});

  factory AreaSummaryListDto.fromJson(Map<String, dynamic> json) {
    final items = json['items'];
    if (items is! List) {
      throw const FormatException('Unexpected items');
    }
    return AreaSummaryListDto(
      items: [for (final item in items) AreaSummaryDto.fromJson(_map(item))],
    );
  }

  final List<AreaSummaryDto> items;
}

Map<String, dynamic> _map(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  throw const FormatException('Unexpected items');
}
