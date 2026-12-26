using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
namespace HRShift.Api.Data;
public static class Seed
{
    public static async Task RunAsync(AppDbContext db, IConfiguration cfg, IPasswordHasher<User> hasher)
    {
        if (await db.Users.AnyAsync()) return;
        var password = cfg["Seed:AdminPassword"] ?? throw new InvalidOperationException("Thiếu Seed:AdminPassword (chạy setup.bat).");
        var hr = new Department { Name = "Nhân sự" };
        var sales = new Department { Name = "Kinh doanh" };
        void Add(string email, string name, string code, UserRole role, Department dep)
        {
            var u = new User { Email = email, Role = role, Status = UserStatus.Active };
            u.PasswordHash = hasher.HashPassword(u, password);
            db.Employees.Add(new Employee { User = u, FullName = name, EmployeeCode = code, Department = dep });
        }
        Add((cfg["Seed:AdminEmail"] ?? "admin@hrshift.local").ToLowerInvariant(), "Quản trị viên", "AD001", UserRole.Admin, hr);
        Add("hr@hrshift.local", "Trần Thu Hà", "HR001", UserRole.HR, hr);
        Add("nv1@hrshift.local", "Nguyễn Văn An", "NV001", UserRole.Employee, sales);
        Add("nv2@hrshift.local", "Lê Thị Bình", "NV002", UserRole.Employee, sales);
        await db.SaveChangesAsync();
    }
}
