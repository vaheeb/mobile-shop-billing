import 'package:hive/hive.dart';

part 'workspace_model.g.dart';

@HiveType(typeId: 8)
class WorkspaceModel extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  String name;
  @HiveField(2)
  final DateTime createdAt;
  @HiveField(3)
  final bool isDefault;

  WorkspaceModel({
    required this.id,
    required this.name,
    required this.createdAt,
    this.isDefault = false,
  });

  factory WorkspaceModel.fromJson(Map<String, dynamic> json) => WorkspaceModel(
    id: json['id'] as String,
    name: json['name'] as String,
    createdAt: DateTime.parse(json['created_at'] as String),
    isDefault: (json['is_default'] as int) == 1,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'created_at': createdAt.toIso8601String(),
    'is_default': isDefault ? 1 : 0,
  };
}
