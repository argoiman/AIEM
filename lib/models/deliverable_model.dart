class DivisionDeliverable {
  final String id;
  final String divisionId;
  final String moduleKey;
  final String title;
  final bool isFulfilled;
  final DateTime? fulfilledAt;
  final String? fulfilledBy;

  const DivisionDeliverable({
    required this.id,
    required this.divisionId,
    required this.moduleKey,
    required this.title,
    required this.isFulfilled,
    this.fulfilledAt,
    this.fulfilledBy,
  });

  factory DivisionDeliverable.fromJson(Map<String, dynamic> json) {
    return DivisionDeliverable(
      id: json['id'].toString(),
      divisionId: json['division_id'].toString(),
      moduleKey: json['module_key']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      isFulfilled: json['is_fulfilled'] == true,
      fulfilledAt: DateTime.tryParse(
        json['fulfilled_at']?.toString() ?? '',
      ),
      fulfilledBy: json['fulfilled_by']?.toString(),
    );
  }

  DivisionDeliverable copyWith({bool? isFulfilled, DateTime? fulfilledAt}) {
    return DivisionDeliverable(
      id: id,
      divisionId: divisionId,
      moduleKey: moduleKey,
      title: title,
      isFulfilled: isFulfilled ?? this.isFulfilled,
      fulfilledAt: fulfilledAt,
      fulfilledBy: fulfilledBy,
    );
  }
}
