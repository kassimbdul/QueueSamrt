class BankModel {
  final String id;
  final String name;
  final String branch;
  final String? logoUrl;
  final bool isActive;

  const BankModel({
    required this.id,
    required this.name,
    required this.branch,
    this.logoUrl,
    this.isActive = true,
  });

  factory BankModel.fromJson(Map<String, dynamic> json) => BankModel(
        id: json['id'] as String,
        name: json['name'] as String,
        branch: json['branch'] as String? ?? '',
        logoUrl: json['logo_url'] as String?,
        isActive: json['is_active'] as bool? ?? true,
      );

  String get displayName => '$name\n$branch';
}
