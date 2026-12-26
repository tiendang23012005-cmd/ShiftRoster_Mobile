using HRShift.Api.Contracts;
using HRShift.Api.Data;
using HRShift.Api.Features.Auth;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
namespace HRShift.Api.Features.Users;
[ApiController, Route("api/users"), Authorize(Roles = "HR,Admin")]
public class UsersController(AppDbContext db) : ControllerBase
{
    bool IsSelf(int id) => User.FindFirst("sub")!.Value == id.ToString();

    [HttpGet]
    public async Task<Paged<UserDto>> List(UserStatus? status, int page = 1, int pageSize = 20)
    {
        page = Math.Clamp(page, 1, 100000); pageSize = Math.Clamp(pageSize, 1, 100);
        var q = db.Users.Include(u => u.Employee!).ThenInclude(e => e.Department).Where(u => status == null || u.Status == status);
        var total = await q.CountAsync();
        var items = await q.OrderByDescending(u => u.Id).Skip((page - 1) * pageSize).Take(pageSize).ToListAsync();
        return new(items.Select(AuthController.ToDto).ToList(), total, page, pageSize);
    }

    [HttpPut("{id:int}/status")]
    public async Task<IActionResult> SetStatus(int id, StatusRequest r)
    {
        if (!Enum.TryParse<UserStatus>(r.Status, true, out var s) || !Enum.IsDefined(s) || s == UserStatus.Pending) return BadRequest(new { message = "Trạng thái không hợp lệ." });
        var u = await db.Users.FindAsync(id);
        if (u is null) return NotFound();
        if (IsSelf(id) || (!User.IsInRole("Admin") && u.Role != UserRole.Employee)) return StatusCode(403, new { message = "Không được đổi tài khoản này." });
        u.Status = s;
        await db.SaveChangesAsync();
        if (s == UserStatus.Locked)
            await db.RefreshTokens.Where(t => t.UserId == id && t.RevokedAt == null).ExecuteUpdateAsync(x => x.SetProperty(t => t.RevokedAt, DateTime.UtcNow));
        return NoContent();
    }

    [HttpPut("{id:int}/role"), Authorize(Roles = "Admin")]
    public async Task<IActionResult> SetRole(int id, RoleRequest r)
    {
        if (!Enum.TryParse<UserRole>(r.Role, true, out var role) || !Enum.IsDefined(role)) return BadRequest(new { message = "Vai trò không hợp lệ." });
        var u = await db.Users.FindAsync(id);
        if (u is null) return NotFound();
        if (IsSelf(id)) return StatusCode(403, new { message = "Không thể tự đổi vai trò." });
        u.Role = role;
        await db.SaveChangesAsync();
        return NoContent();
    }
}
