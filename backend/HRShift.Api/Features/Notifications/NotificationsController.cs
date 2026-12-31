using HRShift.Api.Data;
using HRShift.Api.Features.Leaves;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace HRShift.Api.Features.Notifications;

[ApiController]
[Route("api/notifications")]
[Authorize]
public class NotificationsController(AppDbContext db) : ControllerBase
{
    private int UserId => int.Parse(User.FindFirst("sub")!.Value);

    // GET /api/notifications?page=1&pageSize=20&unreadOnly=false
    [HttpGet]
    public async Task<IActionResult> GetNotifications(
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20,
        [FromQuery] bool unreadOnly = false)
    {
        page = Math.Clamp(page, 1, 100_000);
        pageSize = Math.Clamp(pageSize, 1, 50);

        var userId = UserId;

        var mine = db.Notifications
            .AsNoTracking()
            .Where(x => x.UserId == userId);

        var totalCount = await mine.CountAsync();
        var unreadCount = await mine.CountAsync(x => !x.IsRead);

        var query = unreadOnly
            ? mine.Where(x => !x.IsRead)
            : mine;

        var notifications = await query
            .OrderByDescending(x => x.CreatedAt)
            .ThenByDescending(x => x.Id)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync();

        var items = notifications
            .Select(x => new NotificationDto(
                x.Id,
                x.Title,
                x.Message,
                x.LeaveRequestId,
                x.IsRead,
                DateTime.SpecifyKind(x.CreatedAt, DateTimeKind.Utc)))
            .ToList();

        var filteredCount = unreadOnly ? unreadCount : totalCount;

        return Ok(new NotificationPageDto(
            items,
            page,
            pageSize,
            totalCount,
            unreadCount,
            page * pageSize < filteredCount));
    }

    [HttpGet("unread-count")]
    public async Task<IActionResult> GetUnreadCount()
    {
        var count = await db.Notifications
            .CountAsync(x =>
                x.UserId == UserId &&
                !x.IsRead);

        return Ok(new
        {
            unreadCount = count
        });
    }

    [HttpPut("{id:int}/read")]
    public async Task<IActionResult> MarkAsRead(int id)
    {
        var notification = await db.Notifications
            .FirstOrDefaultAsync(x =>
                x.Id == id &&
                x.UserId == UserId);

        if (notification == null)
        {
            return NotFound(new
            {
                message = "Không tìm thấy thông báo."
            });
        }

        if (!notification.IsRead)
        {
            notification.IsRead = true;
            await db.SaveChangesAsync();
        }

        return Ok(new
        {
            message = "Đã đánh dấu thông báo đã đọc."
        });
    }

    [HttpPut("read-all")]
    public async Task<IActionResult> MarkAllAsRead()
    {
        var count = await db.Notifications
            .Where(x =>
                x.UserId == UserId &&
                !x.IsRead)
            .ExecuteUpdateAsync(s =>
                s.SetProperty(x => x.IsRead, true));

        return Ok(new
        {
            message = "Đã đọc tất cả thông báo.",
            updatedCount = count
        });
    }
}