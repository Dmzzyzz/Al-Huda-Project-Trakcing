class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    this.refTable,
    this.refId,
    this.createdAt,
    this.readAt,
  });

  final int id;
  final String title;
  final String message;
  final String type;
  final bool isRead;
  final String? refTable;
  final int? refId;
  final String? createdAt;
  final String? readAt;

  factory NotificationModel.fromJson(Map<String, dynamic> json) =>
      NotificationModel(
        id: int.tryParse('${json['id']}') ?? 0,
        title: '${json['title'] ?? ''}',
        message: '${json['message'] ?? ''}',
        type: '${json['type'] ?? 'INFO'}',
        isRead: '${json['is_read'] ?? '0'}' == '1',
        refTable: json['ref_table']?.toString(),
        refId: int.tryParse('${json['ref_id']}'),
        createdAt: json['created_at']?.toString(),
        readAt: json['read_at']?.toString(),
      );
}
