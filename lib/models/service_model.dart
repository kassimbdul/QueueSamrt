class ServiceModel {
  final String id;
  final String name;
  final String icon;
  final int sortOrder;

  const ServiceModel({
    required this.id,
    required this.name,
    required this.icon,
    this.sortOrder = 0,
  });

  factory ServiceModel.fromJson(Map<String, dynamic> json) => ServiceModel(
        id: json['id'] as String,
        name: json['name'] as String,
        icon: json['icon'] as String? ?? 'generic',
        sortOrder: json['sort_order'] as int? ?? 0,
      );
}
