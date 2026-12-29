using HRShift.Api.Common;
using HRShift.Api.Data;
using Microsoft.EntityFrameworkCore;

namespace HRShift.Api.Features.Notifications;

public class NotificationService(AppDbContext db)
    : INotificationService
{
    public async Task SendAsync(
        int userId,
        string title,
        string message)
    {
        if (string.IsNullOrWhiteSpace(title))
        {
            throw new ArgumentException(
                "Tiêu đề thông báo không được để trống.");
        }

        if (string.IsNullOrWhiteSpace(message))
        {
            throw new ArgumentException(
                "Nội dung thông báo không được để trống.");
        }

        if (title.Trim().Length > 150)
        {
            throw new ArgumentException(
                "Tiêu đề không được vượt quá 150 ký tự.");
        }

        if (message.Trim().Length > 1000)
        {
            throw new ArgumentException(
                "Nội dung không được vượt quá 1000 ký tự.");
        }

        var userExists = await db.Users
            .AnyAsync(x => x.Id == userId);

        if (!userExists)
        {
            throw new ArgumentException(
                "Không tìm thấy người nhận thông báo.");
        }

        var notification = new Notification
        {
            UserId = userId,
            Title = title.Trim(),
            Message = message.Trim(),
            IsRead = false,
            CreatedAt = DateTime.UtcNow
        };

        db.Notifications.Add(notification);

        await db.SaveChangesAsync();
    }
}