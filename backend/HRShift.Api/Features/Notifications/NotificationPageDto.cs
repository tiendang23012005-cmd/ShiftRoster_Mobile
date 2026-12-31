using HRShift.Api.Features.Leaves;

namespace HRShift.Api.Features.Notifications;

public record NotificationPageDto(
    IReadOnlyList<NotificationDto> Items,
    int Page,
    int PageSize,
    int TotalCount,
    int UnreadCount,
    bool HasMore);
