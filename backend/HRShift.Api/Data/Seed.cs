using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
namespace HRShift.Api.Data;
public static class Seed
{
    public static async Task RunAsync(AppDbContext db, IConfiguration cfg, IPasswordHasher<User> hasher)
    {
        if (!await db.Users.AnyAsync())
        {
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

        if (!await db.Shifts.AnyAsync())
        {
            var morning = new Shift { Name = "Ca sáng", StartTime = new TimeOnly(8, 0), EndTime = new TimeOnly(12, 0) };
            var afternoon = new Shift { Name = "Ca chiều", StartTime = new TimeOnly(13, 0), EndTime = new TimeOnly(17, 0) };
            var night = new Shift { Name = "Ca đêm", StartTime = new TimeOnly(22, 0), EndTime = new TimeOnly(6, 0) };
            db.Shifts.AddRange(morning, afternoon, night);

            var hq = new WorkLocation
            {
                Name = "Văn phòng chính",
                Address = "Quận 1, TP. Hồ Chí Minh",
                Latitude = 10.776889,
                Longitude = 106.700806,
                RadiusMeters = 150
            };
            var branch = new WorkLocation
            {
                Name = "Chi nhánh Thủ Đức",
                Address = "TP. Thủ Đức, TP. Hồ Chí Minh",
                Latitude = 10.850516,
                Longitude = 106.771901,
                RadiusMeters = 200
            };
            if (!await db.WorkLocations.AnyAsync())
                db.WorkLocations.AddRange(hq, branch);

            await db.SaveChangesAsync();

            var firstLoc = await db.WorkLocations.OrderBy(l => l.Id).FirstOrDefaultAsync();
            var secondLoc = await db.WorkLocations.OrderBy(l => l.Id).Skip(1).FirstOrDefaultAsync() ?? firstLoc;
            var nv1 = await db.Employees.Include(e => e.User).FirstOrDefaultAsync(e => e.User.Email == "nv1@hrshift.local");
            var nv2 = await db.Employees.Include(e => e.User).FirstOrDefaultAsync(e => e.User.Email == "nv2@hrshift.local");

            if (firstLoc is not null && !await db.WorkSchedules.AnyAsync())
            {
                var today = DateOnly.FromDateTime(DateTime.Today);
                var monday = today.AddDays(-(((int)today.DayOfWeek + 6) % 7));
                var samples = new List<WorkSchedule>();
                if (nv1 is not null)
                {
                    samples.Add(new() { EmployeeId = nv1.Id, ShiftId = morning.Id, WorkLocationId = firstLoc.Id, WorkDate = monday, Note = "Ca trực đầu tuần" });
                    samples.Add(new() { EmployeeId = nv1.Id, ShiftId = afternoon.Id, WorkLocationId = firstLoc.Id, WorkDate = monday.AddDays(1) });
                    samples.Add(new() { EmployeeId = nv1.Id, ShiftId = night.Id, WorkLocationId = secondLoc!.Id, WorkDate = monday.AddDays(2), Note = "Ca trực qua đêm" });
                    samples.Add(new() { EmployeeId = nv1.Id, ShiftId = morning.Id, WorkLocationId = firstLoc.Id, WorkDate = monday.AddDays(4) });
                }
                if (nv2 is not null)
                {
                    samples.Add(new() { EmployeeId = nv2.Id, ShiftId = afternoon.Id, WorkLocationId = firstLoc.Id, WorkDate = monday });
                    samples.Add(new() { EmployeeId = nv2.Id, ShiftId = morning.Id, WorkLocationId = secondLoc!.Id, WorkDate = monday.AddDays(1) });
                    samples.Add(new() { EmployeeId = nv2.Id, ShiftId = morning.Id, WorkLocationId = firstLoc.Id, WorkDate = monday.AddDays(3) });
                    samples.Add(new() { EmployeeId = nv2.Id, ShiftId = afternoon.Id, WorkLocationId = firstLoc.Id, WorkDate = monday.AddDays(3) });
                }
                if (samples.Count > 0)
                {
                    db.WorkSchedules.AddRange(samples);
                    await db.SaveChangesAsync();
                }
            }
        }

        var employees = await db.Employees
            .Include(e => e.User)
            .ToListAsync();

        var currentYear = DateTime.UtcNow.AddHours(7).Year;

        var existingBalances = await db.LeaveBalances
            .Where(x => x.Year == currentYear)
            .Select(x => x.EmployeeId)
            .ToListAsync();

        foreach (var employee in employees)
        {
            if (string.IsNullOrWhiteSpace(employee.Position))
            {
                employee.Position = employee.EmployeeCode switch
                {
                    "AD001" => "Quản trị viên",
                    "HR001" => "Chuyên viên nhân sự",
                    "NV001" => "Nhân viên kinh doanh",
                    "NV002" => "Nhân viên kinh doanh",
                    _ => employee.Position
                };
            }

            if (employee.User.Status != UserStatus.Active)
                continue;

            if (employee.User.Role != UserRole.Employee &&
                employee.User.Role != UserRole.HR)
                continue;

            if (!existingBalances.Contains(employee.Id))
            {
                db.LeaveBalances.Add(new LeaveBalance
                {
                    EmployeeId = employee.Id,
                    Year = currentYear,
                    TotalDays = 12,
                    UsedDays = 0
                });
            }
        }

        await db.SaveChangesAsync();
    }
}
