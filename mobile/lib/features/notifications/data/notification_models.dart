class NotificationPage {
  final List<NotificationModel> items;
  final int totalCount;
  final int unreadCount;
  final bool hasMore;

  const NotificationPage({
    required this.items,
    required this.totalCount,
    required this.unreadCount,
    required this.hasMore,
  });

  factory NotificationPage.fromJson(Map<String, dynamic> json) {
    return NotificationPage(
      items: (json['items'] as List)
          .map(
            (item) => NotificationModel.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      totalCount: (json['totalCount'] as num).toInt(),
      unreadCount: (json['unreadCount'] as num).toInt(),
      hasMore: json['hasMore'] as bool,
    );
  }
}

class NotificationModel {
  final int id;
  final String title;
  final String message;
  final int? leaveRequestId;
  final bool isRead;
  final DateTime createdAt;

  const NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    this.leaveRequestId,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(
      Map<String, dynamic> json,
      ) {
    return NotificationModel(
      id: (json['id'] as num).toInt(),
      title: json['title'] as String,
      message: json['message'] as String,
      leaveRequestId:
      (json['leaveRequestId'] as num?)?.toInt(),
      isRead: json['isRead'] as bool,
      createdAt: DateTime.parse(
        json['createdAt'] as String,
      ).toLocal(),
    );
  }

  NotificationModel copyWith({
    bool? isRead,
  }) {
    return NotificationModel(
      id: id,
      title: title,
      message: message,
      leaveRequestId: leaveRequestId,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  bool get isUnread => !isRead;

  bool get isLeaveNotification {
    return leaveRequestId != null;
  }

  bool get isApproved {
    return title.toLowerCase().contains('đã được duyệt');
  }

  bool get isRejected {
    return title.toLowerCase().contains('bị từ chối');
  }

  String get formattedDate {
    final date = createdAt.toLocal();

    String two(int value) {
      return value.toString().padLeft(2, '0');
    }

    return '${two(date.day)}/${two(date.month)}/${date.year}';
  }

  String get formattedTime {
    final date = createdAt.toLocal();

    String two(int value) {
      return value.toString().padLeft(2, '0');
    }

    return '${two(date.hour)}:${two(date.minute)}';
  }

  String get formattedDateTime {
    return '$formattedDate $formattedTime';
  }

  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.isNegative ||
        difference.inSeconds < 60) {
      return 'Vừa xong';
    }

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} phút trước';
    }

    if (difference.inHours < 24) {
      return '${difference.inHours} giờ trước';
    }

    if (difference.inDays < 7) {
      return '${difference.inDays} ngày trước';
    }

    return formattedDateTime;
  }
}
