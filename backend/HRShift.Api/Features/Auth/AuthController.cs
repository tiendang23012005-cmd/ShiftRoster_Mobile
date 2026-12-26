using HRShift.Api.Contracts;
using HRShift.Api.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
namespace HRShift.Api.Features.Auth;
[ApiController, Route("api/auth")]
public class AuthController(AppDbContext db, TokenService tokens, IPasswordHasher<User> hasher) : ControllerBase
{
    int UserId => int.Parse(User.FindFirst("sub")!.Value);
    IQueryable<User> Users => db.Users.Include(u => u.Employee!).ThenInclude(e => e.Department);
    public static UserDto ToDto(User u) => new(u.Id, u.Email, u.Employee?.FullName ?? "", u.Employee?.EmployeeCode ?? "", u.Role.ToString(), u.Status.ToString(), u.Employee?.Department?.Name);

    [HttpPost("register")]
    public async Task<IActionResult> Register(RegisterRequest r)
    {
        var email = r.Email.Trim().ToLowerInvariant();
        if (await db.Users.AnyAsync(u => u.Email == email)) return Conflict(new { message = "Email đã được đăng ký." });
        var user = new User { Email = email, Role = UserRole.Employee, Status = UserStatus.Pending };
        user.PasswordHash = hasher.HashPassword(user, r.Password);
        db.Employees.Add(new Employee { User = user, FullName = r.FullName.Trim(), Phone = r.Phone, EmployeeCode = "NV" + Guid.NewGuid().ToString("N")[..8].ToUpper() });
        await db.SaveChangesAsync();
        return StatusCode(201, new { message = "Đăng ký thành công. Vui lòng chờ duyệt." });
    }

    [HttpPost("login")]
    public async Task<IActionResult> Login(LoginRequest r)
    {
        var email = r.Email.Trim().ToLowerInvariant();
        var user = await Users.FirstOrDefaultAsync(u => u.Email == email);
        if (user is null || hasher.VerifyHashedPassword(user, user.PasswordHash, r.Password) == PasswordVerificationResult.Failed)
            return Unauthorized(new { message = "Email hoặc mật khẩu không đúng." });
        if (user.Status != UserStatus.Active)
            return StatusCode(403, new { message = user.Status == UserStatus.Pending ? "Tài khoản đang chờ duyệt." : "Tài khoản đã bị khóa." });
        return Ok(await Issue(user));
    }

    [HttpPost("refresh")]
    public async Task<IActionResult> Refresh(RefreshRequest r)
    {
        var hash = TokenService.Hash(r.RefreshToken);
        var now = DateTime.UtcNow;
        var old = await db.RefreshTokens.AsNoTracking().FirstOrDefaultAsync(t => t.TokenHash == hash);
        // Thu hồi nguyên tử: một refresh token chỉ dùng được một lần
        if (old is null || await db.RefreshTokens.Where(t => t.Id == old.Id && t.RevokedAt == null && t.ExpiresAt > now)
                .ExecuteUpdateAsync(s => s.SetProperty(t => t.RevokedAt, now)) == 0) return Unauthorized();
        var user = await Users.FirstAsync(u => u.Id == old.UserId);
        return user.Status == UserStatus.Active ? Ok(await Issue(user)) : Unauthorized();
    }

    [Authorize, HttpPost("logout")]
    public async Task<IActionResult> Logout(RefreshRequest r)
    {
        var hash = TokenService.Hash(r.RefreshToken);
        var id = UserId;
        await db.RefreshTokens.Where(t => t.TokenHash == hash && t.UserId == id && t.RevokedAt == null)
            .ExecuteUpdateAsync(s => s.SetProperty(t => t.RevokedAt, DateTime.UtcNow));
        return NoContent();
    }

    [Authorize, HttpGet("me")]
    public async Task<UserDto> Me() { var id = UserId; return ToDto(await Users.FirstAsync(u => u.Id == id)); }

    async Task<AuthResponse> Issue(User u)
    {
        var refresh = TokenService.NewRefresh();
        db.RefreshTokens.Add(new RefreshToken { UserId = u.Id, TokenHash = TokenService.Hash(refresh), ExpiresAt = DateTime.UtcNow.AddDays(7) });
        await db.SaveChangesAsync();
        return new(tokens.Access(u), refresh, ToDto(u));
    }
}
