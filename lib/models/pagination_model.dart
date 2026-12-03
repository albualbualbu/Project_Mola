// PAGINATION MODEL
class PaginationModel {
  const PaginationModel({
    required this.currentPage,
    required this.perPage,
    required this.total,
    required this.lastPage,
  });

  final int currentPage;
  final int perPage;
  final int total;
  final int lastPage;

  bool get hasNextPage => currentPage < lastPage;

  // JSON PARSING
  factory PaginationModel.fromJson(Map<String, dynamic> json) {
    return PaginationModel(
      currentPage: _parseInt(json['current_page'], fallback: 1),
      perPage: _parseInt(json['per_page'], fallback: 10),
      total: _parseInt(json['total'], fallback: 0),
      lastPage: _parseInt(json['last_page'], fallback: 1),
    );
  }

  static int _parseInt(dynamic value, {required int fallback}) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}
