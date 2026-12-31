import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../../../core/theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../leaves/data/leave_api.dart';
import '../../leaves/screens/leave_detail_screen.dart';
import '../data/notification_api.dart';
import '../data/notification_models.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState
    extends State<NotificationsScreen> {
  late final NotificationApi api;
  late final LeaveApi leaveApi;

  List<NotificationModel> notifications = [];

  bool loading = true;
  bool refreshing = false;
  bool processing = false;
  bool unreadOnly = false;
  bool hasMore = false;

  int page = 1;
  int totalCount = 0;
  int unreadCount = 0;

  String? errorMessage;

  @override
  void initState() {
    super.initState();

    final client = context.read<AuthProvider>().client;

    api = NotificationApi(client);
    leaveApi = LeaveApi(client);

    loadNotifications();
  }

  // Tải lại từ trang đầu (mở màn hình, kéo xuống, đổi bộ lọc)
  Future<void> loadNotifications() async {
    if (refreshing || processing) return;

    setState(() {
      refreshing = true;
      errorMessage = null;
    });

    try {
      final result = await api.getNotifications(
        unreadOnly: unreadOnly,
      );

      if (!mounted) return;

      setState(() {
        notifications = result.items;
        totalCount = result.totalCount;
        unreadCount = result.unreadCount;
        hasMore = result.hasMore;
        page = 1;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = ApiClient.message(e);
      });
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
          refreshing = false;
        });
      }
    }
  }

  Future<void> loadMore() async {
    if (refreshing || processing || !hasMore) return;

    setState(() {
      refreshing = true;
    });

    try {
      final result = await api.getNotifications(
        page: page + 1,
        unreadOnly: unreadOnly,
      );

      if (!mounted) return;

      setState(() {
        // Bỏ mục trùng khi có thông báo mới làm lệch trang
        final ids = notifications.map((item) => item.id).toSet();

        notifications = [
          ...notifications,
          ...result.items.where((item) => !ids.contains(item.id)),
        ];
        totalCount = result.totalCount;
        unreadCount = result.unreadCount;
        hasMore = result.hasMore;
        page++;
      });
    } catch (e) {
      if (!mounted) return;

      showMessage(
        ApiClient.message(e),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          refreshing = false;
        });
      }
    }
  }

  void changeFilter(bool value) {
    if (refreshing || processing || unreadOnly == value) return;

    setState(() {
      unreadOnly = value;
      notifications = [];
      hasMore = false;
      loading = true;
    });

    loadNotifications();
  }

  void showMessage(
      String message, {
        bool isError = false,
      }) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError
            ? const Color(0xFFD32F2F)
            : C.teal,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: Colors.white,
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> markAllAsRead() async {
    if (processing || refreshing || unreadCount == 0) {
      return;
    }

    var success = false;

    setState(() {
      processing = true;
    });

    try {
      final message = await api.markAllAsRead();

      if (!mounted) return;

      setState(() {
        notifications = notifications
            .map((item) => item.copyWith(isRead: true))
            .toList();
        unreadCount = 0;
      });

      success = true;
      showMessage(message);
    } catch (e) {
      if (!mounted) return;

      showMessage(
        ApiClient.message(e),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          processing = false;
        });
      }
    }

    // Lấy lại danh sách để khớp với máy chủ (bộ lọc chưa đọc)
    if (success && mounted) {
      await loadNotifications();
    }
  }

  Future<void> openNotification(
      NotificationModel notification,
      ) async {
    if (processing || refreshing) return;

    var marked = false;

    setState(() {
      processing = true;
    });

    try {
      if (notification.isUnread) {
        await api.markAsRead(notification.id);

        marked = true;

        if (!mounted) return;

        setState(() {
          if (unreadCount > 0) unreadCount--;

          notifications = notifications.map((item) {
            if (item.id == notification.id) {
              return item.copyWith(isRead: true);
            }

            return item;
          }).toList();
        });
      }

      if (notification.leaveRequestId != null) {
        final leave = await leaveApi.getLeaveById(
          notification.leaveRequestId!,
        );

        if (!mounted) return;

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LeaveDetailScreen(
              leave: leave,
              allowCancel: false,
            ),
          ),
        );
      } else {
        if (!mounted) return;

        await showNotificationDetail(notification);
      }
    } catch (e) {
      if (!mounted) return;

      showMessage(
        ApiClient.message(e),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          processing = false;
        });
      }
    }

    // Đang lọc "Chưa đọc" thì bỏ mục vừa đọc và tải lại cho đúng trang
    if (marked && unreadOnly && mounted) {
      await loadNotifications();
    }
  }

  Color notificationColor(NotificationModel item) {
    if (item.isApproved) {
      return C.teal;
    }

    if (item.isRejected) {
      return const Color(0xFFD32F2F);
    }

    return C.violet;
  }

  IconData notificationIcon(NotificationModel item) {
    if (item.isApproved) {
      return Icons.check_circle_rounded;
    }

    if (item.isRejected) {
      return Icons.cancel_rounded;
    }

    return Icons.notifications_rounded;
  }

  Future<void> showNotificationDetail(
      NotificationModel notification,
      ) async {
    final color = notificationColor(notification);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  notificationIcon(notification),
                  color: color,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Text(
                  notification.title,
                  style: const TextStyle(
                    color: C.navy,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.message,
                  style: const TextStyle(
                    color: Color(0xFF58657A),
                    fontSize: 15,
                    height: 1.6,
                  ),
                ),

                const SizedBox(height: 18),

                Row(
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      color: Colors.blueGrey,
                      size: 17,
                    ),

                    const SizedBox(width: 6),

                    Expanded(
                      child: Text(
                        notification.formattedDateTime,
                        style: const TextStyle(
                          color: Colors.blueGrey,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Đóng'),
            ),
          ],
        );
      },
    );
  }

  Widget buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            C.navy,
            Color(0xFF33467F),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: C.navy.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.notifications_active_rounded,
              color: C.amber,
              size: 32,
            ),
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Thông báo chưa đọc',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  '$unreadCount thông báo',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  'Tổng cộng $totalCount thông báo',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildFilterButton({
    required String title,
    required bool selected,
    required VoidCallback onPressed,
  }) {
    return Expanded(
      child: Material(
        color: selected ? C.navy : Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(
              vertical: 14,
              horizontal: 8,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected
                    ? C.navy
                    : const Color(0xFFE1E5EF),
              ),
            ),
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? Colors.white : C.navy,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildFilters() {
    return Row(
      children: [
        buildFilterButton(
          title: 'Tất cả ($totalCount)',
          selected: !unreadOnly,
          onPressed: () => changeFilter(false),
        ),

        const SizedBox(width: 12),

        buildFilterButton(
          title: 'Chưa đọc ($unreadCount)',
          selected: unreadOnly,
          onPressed: () => changeFilter(true),
        ),
      ],
    );
  }

  Widget buildNotificationCard(
      NotificationModel item,
      ) {
    final color = notificationColor(item);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: item.isUnread
            ? const Color(0xFFF0F3FF)
            : Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: processing || refreshing
              ? null
              : () => openNotification(item),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: item.isUnread
                    ? C.violet.withValues(alpha: 0.25)
                    : const Color(0xFFE6EAF2),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    notificationIcon(item),
                    color: color,
                    size: 25,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              item.title,
                              style: TextStyle(
                                color: C.navy,
                                fontSize: 15,
                                fontWeight: item.isUnread
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                height: 1.4,
                              ),
                            ),
                          ),

                          if (item.isUnread) ...[
                            const SizedBox(width: 8),

                            Container(
                              width: 10,
                              height: 10,
                              margin: const EdgeInsets.only(
                                top: 5,
                              ),
                              decoration: const BoxDecoration(
                                color: C.violet,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),

                      const SizedBox(height: 7),

                      Text(
                        item.message,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF58657A),
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 12),

                      Row(
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            color: Colors.blueGrey,
                            size: 15,
                          ),

                          const SizedBox(width: 5),

                          Expanded(
                            child: Text(
                              item.timeAgo,
                              style: const TextStyle(
                                color: Colors.blueGrey,
                                fontSize: 12,
                              ),
                            ),
                          ),

                          if (item.isLeaveNotification)
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              color: C.violet,
                              size: 14,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 45,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: C.violet.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(
              unreadOnly
                  ? Icons.mark_email_read_outlined
                  : Icons.notifications_none_rounded,
              size: 50,
              color: C.violet,
            ),
          ),

          const SizedBox(height: 20),

          Text(
            unreadOnly
                ? 'Bạn đã đọc tất cả thông báo'
                : 'Chưa có thông báo',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: C.navy,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            unreadOnly
                ? 'Hiện không còn thông báo chưa đọc.'
                : 'Các thông báo mới sẽ xuất hiện tại đây.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.blueGrey,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildErrorState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Colors.redAccent,
            size: 50,
          ),

          const SizedBox(height: 14),

          Text(
            errorMessage ?? 'Không thể tải thông báo.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: C.navy,
              fontSize: 14,
            ),
          ),

          const SizedBox(height: 14),

          OutlinedButton.icon(
            onPressed: refreshing
                ? null
                : loadNotifications,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Thử lại'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = notifications;

    return Scaffold(
      backgroundColor: C.bg,

      appBar: AppBar(
        backgroundColor: C.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Thông báo',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Làm mới',
            onPressed: refreshing || processing
                ? null
                : loadNotifications,
            icon: const Icon(
              Icons.refresh_rounded,
              color: Colors.white,
            ),
          ),
        ],
      ),

      body: loading
          ? const Center(
        child: CircularProgressIndicator(
          color: C.navy,
        ),
      )
          : RefreshIndicator(
        color: C.navy,
        onRefresh: loadNotifications,
        child: ListView.builder(
          physics:
          const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            16,
            18,
            16,
            30,
          ),
          itemCount: 1 +
              (errorMessage != null || items.isEmpty
                  ? 1
                  : items.length + (hasMore ? 1 : 0)),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                children: [
                  buildHeader(),

                  const SizedBox(height: 18),

                  buildFilters(),

                  const SizedBox(height: 16),

                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Danh sách',
                          style: TextStyle(
                            color: C.navy,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),

                      TextButton.icon(
                        onPressed: unreadCount == 0 ||
                            processing ||
                            refreshing
                            ? null
                            : markAllAsRead,
                        icon: const Icon(
                          Icons.done_all_rounded,
                          size: 19,
                        ),
                        label: const Text(
                          'Đọc tất cả',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: C.violet,
                        ),
                      ),
                    ],
                  ),

                  if (processing)
                    const LinearProgressIndicator(
                      color: C.violet,
                    ),

                  const SizedBox(height: 12),
                ],
              );
            }

            if (errorMessage != null) {
              return buildErrorState();
            }

            if (items.isEmpty) {
              return buildEmptyState();
            }

            if (index > items.length) {
              return TextButton(
                onPressed: refreshing || processing ? null : loadMore,
                child: Text(refreshing ? 'Đang tải...' : 'Tải thêm'),
              );
            }

            return buildNotificationCard(
              items[index - 1],
            );
          },
        ),
      ),
    );
  }
}
