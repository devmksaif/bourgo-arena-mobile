import 'package:json_annotation/json_annotation.dart';

part 'completed_item_model.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class CompletedItemModel {
  final String type;
  final String? typeLabel;
  final String id;
  final String? date;
  @JsonKey(name: 'name')
  final String? label;
  @JsonKey(name: 'course_name')
  final String? courseName;
  @JsonKey(name: 'activity_title')
  final String? activityTitle;
  final String? status;
  final String? completedAt;

  const CompletedItemModel({
    required this.type,
    required this.typeLabel,
    required this.id,
    this.date,
    this.label,
    this.courseName,
    this.activityTitle,
    this.status,
    this.completedAt,
  });

  String? get name => label ?? courseName ?? activityTitle;

  factory CompletedItemModel.fromJson(Map<String, dynamic> json) {
    // Backend emits `id` as an int; coerce so the generated cast holds.
    final normalized = {...json, 'id': (json['id'] ?? '').toString()};
    return _$CompletedItemModelFromJson(normalized);
  }

  Map<String, dynamic> toJson() => _$CompletedItemModelToJson(this);
}
