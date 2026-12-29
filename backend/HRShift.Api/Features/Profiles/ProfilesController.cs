using HRShift.Api.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace HRShift.Api.Features.Profiles;

[ApiController]
[Route("api/profiles")]
[Authorize]
public class ProfilesController(
    AppDbContext db,
    IPasswordHasher<User> hasher) : ControllerBase
{
    private int UserId => int.Parse(User.FindFirst("sub")!.Value);

    private static ProfileDto ToDto(Employee employee)
    {
        return new ProfileDto(
            employee.UserId,
            employee.Id,
            employee.EmployeeCode,
            employee.FullName,
            employee.User.Email,
            employee.Phone,
            employee.Address,
            employee.Position,
            employee.Department?.Name,
            employee.User.Role.ToString(),
            employee.User.Status.ToString(),
            DateTime.SpecifyKind(
                employee.User.CreatedAt,
                DateTimeKind.Utc)
        );
    }

    [HttpGet("me")]
    public async Task<IActionResult> GetMyProfile()
    {
        var employee = await db.Employees
            .AsNoTracking()
            .Include(x => x.User)
            .Include(x => x.Department)
            .FirstOrDefaultAsync(x => x.UserId == UserId);

        if (employee == null)
        {
            return NotFound(new
            {
                message = "Không tìm thấy hồ sơ cá nhân."
            });
        }

        return Ok(ToDto(employee));
    }

    [HttpPut("me")]
    public async Task<IActionResult> UpdateMyProfile(
        [FromBody] UpdateProfileRequest request)
    {
        var employee = await db.Employees
            .Include(x => x.User)
            .Include(x => x.Department)
            .FirstOrDefaultAsync(x => x.UserId == UserId);

        if (employee == null)
        {
            return NotFound(new
            {
                message = "Không tìm thấy hồ sơ cá nhân."
            });
        }

        employee.Phone = string.IsNullOrWhiteSpace(request.Phone)
            ? null
            : request.Phone.Trim();

        employee.Address = string.IsNullOrWhiteSpace(request.Address)
            ? null
            : request.Address.Trim();

        await db.SaveChangesAsync();

        return Ok(new
        {
            message = "Cập nhật hồ sơ thành công.",
            profile = ToDto(employee)
        });
    }

    [HttpPut("change-password")]
    public async Task<IActionResult> ChangePassword(
        [FromBody] ChangePasswordRequest request)
    {
        var user = await db.Users
            .AsNoTracking()
            .FirstOrDefaultAsync(x => x.Id == UserId);

        if (user == null)
        {
            return NotFound(new
            {
                message = "Không tìm thấy tài khoản."
            });
        }

        var verificationResult = hasher.VerifyHashedPassword(
            user,
            user.PasswordHash,
            request.CurrentPassword
        );

        if (verificationResult == PasswordVerificationResult.Failed)
        {
            return BadRequest(new
            {
                message = "Mật khẩu hiện tại không chính xác."
            });
        }

        if (request.CurrentPassword == request.NewPassword)
        {
            return BadRequest(new
            {
                message = "Mật khẩu mới phải khác mật khẩu hiện tại."
            });
        }

        if (request.NewPassword != request.ConfirmPassword)
        {
            return BadRequest(new
            {
                message = "Mật khẩu xác nhận không khớp."
            });
        }

        if (string.IsNullOrWhiteSpace(request.NewPassword)
            || request.NewPassword.Length < 8)
        {
            return BadRequest(new
            {
                message = "Mật khẩu mới phải có ít nhất 8 ký tự."
            });
        }

        var newPasswordHash = hasher.HashPassword(
            user,
            request.NewPassword
        );

        await using var transaction =
            await db.Database.BeginTransactionAsync();

        var updated = await db.Users
            .Where(x => x.Id == UserId
                && x.PasswordHash == user.PasswordHash
                && x.Status == UserStatus.Active)
            .ExecuteUpdateAsync(s => s
                .SetProperty(x => x.PasswordHash, newPasswordHash));

        if (updated == 0)
        {
            return Conflict(new
            {
                message = "Thông tin tài khoản đã thay đổi. Vui lòng thử lại."
            });
        }

        var now = DateTime.UtcNow;

        await db.RefreshTokens
            .Where(x =>
                x.UserId == UserId &&
                x.RevokedAt == null)
            .ExecuteUpdateAsync(s => s
                .SetProperty(x => x.RevokedAt, now));

        await transaction.CommitAsync();

        return Ok(new
        {
            message = "Đổi mật khẩu thành công. Vui lòng đăng nhập lại."
        });
    }

    [HttpGet("employees")]
    [Authorize(Roles = "HR")]
    public async Task<IActionResult> GetEmployees(
        [FromQuery] string? keyword)
    {
        var query = db.Employees
            .AsNoTracking()
            .Include(x => x.User)
            .Include(x => x.Department)
            .Where(x => x.User.Role == UserRole.Employee);

        if (!string.IsNullOrWhiteSpace(keyword))
        {
            var search = keyword.Trim();

            query = query.Where(x =>
                x.FullName.Contains(search) ||
                x.EmployeeCode.Contains(search) ||
                x.User.Email.Contains(search));
        }

        var employees = await query
            .OrderBy(x => x.EmployeeCode)
            .ToListAsync();

        var result = employees.Select(x => new EmployeeListDto(
            x.Id,
            x.UserId,
            x.EmployeeCode,
            x.FullName,
            x.User.Email,
            x.Phone,
            x.Address,
            x.Position,
            x.Department?.Name,
            x.User.Role.ToString(),
            x.User.Status.ToString()
        ));

        return Ok(result);
    }
}