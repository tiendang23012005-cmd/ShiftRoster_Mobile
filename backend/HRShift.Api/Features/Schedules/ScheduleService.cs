using HRShift.Api.Contracts;
using HRShift.Api.Data;
using Microsoft.EntityFrameworkCore;

namespace HRShift.Api.Features.Schedules;

public sealed record ServiceResult<T>(
    int StatusCode,
    T? Data = default,
    string? Error = null)
{
    public static ServiceResult<T> Ok(T data)
        => new(200, data);

    public static ServiceResult<T> Created(T data)
        => new(201, data);

    public static ServiceResult<T> NoContent()
        => new(204);

    public static ServiceResult<T> Fail(int code, string error)
        => new(code, default, error);
}

public class ScheduleService(AppDbContext db)
{
    // --- Helpers ---

    public static (DateTime Start, DateTime End) GetInterval(
        DateOnly workDate,
        TimeOnly startTime,
        TimeOnly endTime)
    {
        var start = workDate.ToDateTime(startTime);

        var endDate = endTime < startTime
            ? workDate.AddDays(1)
            : workDate;

        return (start, endDate.ToDateTime(endTime));
    }

    public static bool Overlaps(
        (DateTime Start, DateTime End) a,
        (DateTime Start, DateTime End) b)
        => a.Start < b.End && b.Start < a.End;

    static ShiftDto ToDto(Shift s)
        => new(
            s.Id,
            s.Name,
            s.StartTime,
            s.EndTime,
            s.IsOvernight,
            s.IsActive,
            s.CreatedAt
        );

    static WorkLocationDto ToDto(WorkLocation l)
        => new(
            l.Id,
            l.Name,
            l.Address,
            l.Latitude,
            l.Longitude,
            l.RadiusMeters,
            l.IsActive,
            l.CreatedAt
        );

    static WorkScheduleDto ToDto(WorkSchedule w)
        => new(
            w.Id,
            w.EmployeeId,
            w.Employee.EmployeeCode,
            w.Employee.FullName,
            w.Employee.Department?.Name,
            w.ShiftId,
            w.Shift.Name,
            w.Shift.StartTime,
            w.Shift.EndTime,
            w.Shift.IsOvernight,
            w.WorkLocationId,
            w.WorkLocation.Name,
            w.WorkLocation.Address,
            w.WorkDate,
            w.Status.ToString(),
            w.Note,
            w.CreatedAt,
            w.UpdatedAt
        );

    IQueryable<WorkSchedule> FullSchedules => db.WorkSchedules
        .Include(w => w.Employee)
            .ThenInclude(e => e.Department)
        .Include(w => w.Shift)
        .Include(w => w.WorkLocation);

    // --- Shifts ---

    public async Task<Paged<ShiftDto>> ListShiftsAsync(
        bool? isActive,
        int page,
        int pageSize)
    {
        page = Math.Clamp(page, 1, 100000);
        pageSize = Math.Clamp(pageSize, 1, 100);

        var q = db.Shifts
            .AsNoTracking()
            .Where(s => isActive == null ||
                        s.IsActive == isActive);

        var total = await q.CountAsync();

        var items = await q
            .OrderBy(s => s.StartTime)
            .ThenBy(s => s.Id)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync();

        return new(
            items.Select(ToDto).ToList(),
            total,
            page,
            pageSize
        );
    }

    public async Task<ServiceResult<ShiftDto>> GetShiftAsync(int id)
    {
        var shift = await db.Shifts
            .AsNoTracking()
            .FirstOrDefaultAsync(s => s.Id == id);

        return shift is null
            ? ServiceResult<ShiftDto>.Fail(
                404, "Không tìm thấy ca làm.")
            : ServiceResult<ShiftDto>.Ok(ToDto(shift));
    }

    public async Task<ServiceResult<ShiftDto>> CreateShiftAsync(
        ShiftUpsertRequest req)
    {
        var name = req.Name.Trim();

        if (string.IsNullOrEmpty(name))
        {
            return ServiceResult<ShiftDto>.Fail(
                400,
                "Tên ca làm không được để trống.");
        }

        if (req.StartTime == req.EndTime)
        {
            return ServiceResult<ShiftDto>.Fail(
                400,
                "Giờ bắt đầu và giờ kết thúc không được trùng nhau.");
        }

        if (await db.Shifts.AnyAsync(
            s => s.Name.ToLower() == name.ToLower()))
        {
            return ServiceResult<ShiftDto>.Fail(
                409,
                "Tên ca làm đã tồn tại.");
        }

        var shift = new Shift
        {
            Name = name,
            StartTime = req.StartTime,
            EndTime = req.EndTime,
            IsActive = req.IsActive,
            CreatedAt = DateTime.UtcNow
        };

        db.Shifts.Add(shift);

        await db.SaveChangesAsync();

        return ServiceResult<ShiftDto>.Created(ToDto(shift));
    }

    public async Task<ServiceResult<ShiftDto>> UpdateShiftAsync(
        int id,
        ShiftUpsertRequest req)
    {
        var shift = await db.Shifts.FindAsync(id);

        if (shift is null)
        {
            return ServiceResult<ShiftDto>.Fail(
                404,
                "Không tìm thấy ca làm.");
        }

        var name = req.Name.Trim();

        if (string.IsNullOrEmpty(name))
        {
            return ServiceResult<ShiftDto>.Fail(
                400,
                "Tên ca làm không được để trống.");
        }

        if (req.StartTime == req.EndTime)
        {
            return ServiceResult<ShiftDto>.Fail(
                400,
                "Giờ bắt đầu và giờ kết thúc không được trùng nhau.");
        }

        if (await db.Shifts.AnyAsync(s =>
            s.Id != id &&
            s.Name.ToLower() == name.ToLower()))
        {
            return ServiceResult<ShiftDto>.Fail(
                409,
                "Tên ca làm đã tồn tại.");
        }

        if (shift.StartTime != req.StartTime ||
            shift.EndTime != req.EndTime)
        {
            var affectedSchedules = await db.WorkSchedules
                .AsNoTracking()
                .Include(w => w.Employee)
                .Where(w =>
                    w.ShiftId == id &&
                    w.Status != WorkScheduleStatus.Cancelled)
                .ToListAsync();

            if (affectedSchedules.Count > 0)
            {
                var employeeIds = affectedSchedules
                    .Select(w => w.EmployeeId)
                    .Distinct()
                    .ToList();

                var minDate = affectedSchedules
                    .Min(w => w.WorkDate)
                    .AddDays(-1);

                var maxDate = affectedSchedules
                    .Max(w => w.WorkDate)
                    .AddDays(1);

                var nearby = await db.WorkSchedules
                    .AsNoTracking()
                    .Include(w => w.Shift)
                    .Where(w =>
                        employeeIds.Contains(w.EmployeeId) &&
                        w.Status != WorkScheduleStatus.Cancelled &&
                        w.WorkDate >= minDate &&
                        w.WorkDate <= maxDate)
                    .ToListAsync();

                var byEmployee = nearby
                    .GroupBy(w => w.EmployeeId)
                    .ToDictionary(
                        g => g.Key,
                        g => g.ToList());

                foreach (var target in affectedSchedules)
                {
                    var newInterval = GetInterval(
                        target.WorkDate,
                        req.StartTime,
                        req.EndTime);

                    if (!byEmployee.TryGetValue(
                        target.EmployeeId,
                        out var empSchedules))
                    {
                        continue;
                    }

                    foreach (var other in empSchedules)
                    {
                        if (other.Id == target.Id)
                            continue;

                        var otherStart = other.ShiftId == id
                            ? req.StartTime
                            : other.Shift.StartTime;

                        var otherEnd = other.ShiftId == id
                            ? req.EndTime
                            : other.Shift.EndTime;

                        var otherInterval = GetInterval(
                            other.WorkDate,
                            otherStart,
                            otherEnd);

                        if (Overlaps(newInterval, otherInterval))
                        {
                            return ServiceResult<ShiftDto>.Fail(
                                409,
                                $"Không thể đổi giờ ca vì gây chồng lịch " +
                                $"cho {target.Employee.FullName} " +
                                $"ngày {target.WorkDate:dd/MM/yyyy} " +
                                $"với ca \"{other.Shift.Name}\" " +
                                $"({other.WorkDate:dd/MM/yyyy}).");
                        }
                    }
                }
            }
        }

        shift.Name = name;
        shift.StartTime = req.StartTime;
        shift.EndTime = req.EndTime;
        shift.IsActive = req.IsActive;

        await db.SaveChangesAsync();

        return ServiceResult<ShiftDto>.Ok(ToDto(shift));
    }

    public async Task<ServiceResult<object>> DeleteShiftAsync(int id)
    {
        var shift = await db.Shifts.FindAsync(id);

        if (shift is null)
        {
            return ServiceResult<object>.Fail(
                404,
                "Không tìm thấy ca làm.");
        }

        if (await db.WorkSchedules.AnyAsync(w => w.ShiftId == id))
        {
            return ServiceResult<object>.Fail(
                409,
                "Không thể xóa ca làm vì đã có lịch làm việc tham chiếu.");
        }

        db.Shifts.Remove(shift);

        await db.SaveChangesAsync();

        return ServiceResult<object>.NoContent();
    }

    // --- WorkLocations ---

    public async Task<Paged<WorkLocationDto>> ListLocationsAsync(
        bool? isActive,
        int page,
        int pageSize)
    {
        page = Math.Clamp(page, 1, 100000);
        pageSize = Math.Clamp(pageSize, 1, 100);

        var q = db.WorkLocations
            .AsNoTracking()
            .Where(l =>
                isActive == null ||
                l.IsActive == isActive);

        var total = await q.CountAsync();

        var items = await q
            .OrderBy(l => l.Name)
            .ThenBy(l => l.Id)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync();

        return new(
            items.Select(ToDto).ToList(),
            total,
            page,
            pageSize
        );
    }

    public async Task<ServiceResult<WorkLocationDto>> GetLocationAsync(
        int id)
    {
        var loc = await db.WorkLocations
            .AsNoTracking()
            .FirstOrDefaultAsync(l => l.Id == id);

        return loc is null
            ? ServiceResult<WorkLocationDto>.Fail(
                404,
                "Không tìm thấy địa điểm làm việc.")
            : ServiceResult<WorkLocationDto>.Ok(ToDto(loc));
    }

    static string? ValidateLocation(WorkLocationUpsertRequest req)
    {
        if (string.IsNullOrWhiteSpace(req.Name))
            return "Tên địa điểm không được để trống.";

        if (double.IsNaN(req.Latitude) ||
            req.Latitude < -90 ||
            req.Latitude > 90)
        {
            return "Vĩ độ phải nằm trong khoảng -90 đến 90.";
        }

        if (double.IsNaN(req.Longitude) ||
            req.Longitude < -180 ||
            req.Longitude > 180)
        {
            return "Kinh độ phải nằm trong khoảng -180 đến 180.";
        }

        if (req.RadiusMeters <= 0)
            return "Bán kính phải lớn hơn 0 mét.";

        return null;
    }

    public async Task<ServiceResult<WorkLocationDto>> CreateLocationAsync(
        WorkLocationUpsertRequest req)
    {
        var err = ValidateLocation(req);

        if (err is not null)
        {
            return ServiceResult<WorkLocationDto>.Fail(400, err);
        }

        var name = req.Name.Trim();

        if (await db.WorkLocations.AnyAsync(
            l => l.Name.ToLower() == name.ToLower()))
        {
            return ServiceResult<WorkLocationDto>.Fail(
                409,
                "Tên địa điểm làm việc đã tồn tại.");
        }

        var loc = new WorkLocation
        {
            Name = name,
            Address = string.IsNullOrWhiteSpace(req.Address)
                ? null
                : req.Address.Trim(),
            Latitude = req.Latitude,
            Longitude = req.Longitude,
            RadiusMeters = req.RadiusMeters,
            IsActive = req.IsActive,
            CreatedAt = DateTime.UtcNow
        };

        db.WorkLocations.Add(loc);

        await db.SaveChangesAsync();

        return ServiceResult<WorkLocationDto>.Created(ToDto(loc));
    }

    public async Task<ServiceResult<WorkLocationDto>> UpdateLocationAsync(
        int id,
        WorkLocationUpsertRequest req)
    {
        var loc = await db.WorkLocations.FindAsync(id);

        if (loc is null)
        {
            return ServiceResult<WorkLocationDto>.Fail(
                404,
                "Không tìm thấy địa điểm làm việc.");
        }

        var err = ValidateLocation(req);

        if (err is not null)
        {
            return ServiceResult<WorkLocationDto>.Fail(400, err);
        }

        var name = req.Name.Trim();

        if (await db.WorkLocations.AnyAsync(l =>
            l.Id != id &&
            l.Name.ToLower() == name.ToLower()))
        {
            return ServiceResult<WorkLocationDto>.Fail(
                409,
                "Tên địa điểm làm việc đã tồn tại.");
        }

        loc.Name = name;

        loc.Address = string.IsNullOrWhiteSpace(req.Address)
            ? null
            : req.Address.Trim();

        loc.Latitude = req.Latitude;
        loc.Longitude = req.Longitude;
        loc.RadiusMeters = req.RadiusMeters;
        loc.IsActive = req.IsActive;

        await db.SaveChangesAsync();

        return ServiceResult<WorkLocationDto>.Ok(ToDto(loc));
    }

    public async Task<ServiceResult<object>> DeleteLocationAsync(int id)
    {
        var loc = await db.WorkLocations.FindAsync(id);

        if (loc is null)
        {
            return ServiceResult<object>.Fail(
                404,
                "Không tìm thấy địa điểm làm việc.");
        }

        if (await db.WorkSchedules.AnyAsync(
            w => w.WorkLocationId == id))
        {
            return ServiceResult<object>.Fail(
                409,
                "Không thể xóa địa điểm vì đã có lịch làm việc tham chiếu.");
        }

        db.WorkLocations.Remove(loc);

        await db.SaveChangesAsync();

        return ServiceResult<object>.NoContent();
    }

    // --- WorkSchedules ---

    public async Task<Paged<EmployeeOptionDto>> ListEmployeeOptionsAsync(
        int page,
        int pageSize)
    {
        page = Math.Clamp(page, 1, 100000);
        pageSize = Math.Clamp(pageSize, 1, 100);

        var q = db.Employees
            .AsNoTracking()
            .Include(e => e.User)
            .Include(e => e.Department)
            .Where(e => e.User.Status == UserStatus.Active);

        var total = await q.CountAsync();

        var items = await q
            .OrderBy(e => e.FullName)
            .ThenBy(e => e.Id)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .Select(e => new EmployeeOptionDto(
                e.Id,
                e.EmployeeCode,
                e.FullName,
                e.Department != null
                    ? e.Department.Name
                    : null))
            .ToListAsync();

        return new(items, total, page, pageSize);
    }

    public async Task<Paged<WorkScheduleDto>> ListSchedulesAsync(
        DateOnly? from,
        DateOnly? to,
        int? employeeId,
        int? shiftId,
        WorkScheduleStatus? status,
        int page,
        int pageSize)
    {
        page = Math.Clamp(page, 1, 100000);
        pageSize = Math.Clamp(pageSize, 1, 100);

        var q = FullSchedules
            .AsNoTracking()
            .Where(w => from == null || w.WorkDate >= from)
            .Where(w => to == null || w.WorkDate <= to)
            .Where(w => employeeId == null ||
                        w.EmployeeId == employeeId)
            .Where(w => shiftId == null || w.ShiftId == shiftId)
            .Where(w => status == null || w.Status == status);

        var total = await q.CountAsync();

        var items = await q
            .OrderBy(w => w.WorkDate)
            .ThenBy(w => w.Shift.StartTime)
            .ThenBy(w => w.Employee.FullName)
            .Skip((page - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync();

        return new(
            items.Select(ToDto).ToList(),
            total,
            page,
            pageSize
        );
    }

    public async Task<ServiceResult<IReadOnlyList<WorkScheduleDto>>>
        GetMySchedulesAsync(
            int userId,
            DateOnly? from,
            DateOnly? to)
    {
        var emp = await db.Employees
            .AsNoTracking()
            .FirstOrDefaultAsync(e => e.UserId == userId);

        if (emp is null)
        {
            return ServiceResult<IReadOnlyList<WorkScheduleDto>>.Fail(
                404,
                "Không tìm thấy hồ sơ nhân viên.");
        }

        var today = DateOnly.FromDateTime(DateTime.Today);

        var diffToMonday = ((int)today.DayOfWeek + 6) % 7;

        var startDate = from ?? today.AddDays(-diffToMonday);

        var endDate = to ?? startDate.AddDays(6);

        if (endDate < startDate)
        {
            return ServiceResult<IReadOnlyList<WorkScheduleDto>>.Fail(
                400,
                "Ngày kết thúc phải lớn hơn hoặc bằng ngày bắt đầu.");
        }

        var items = await FullSchedules
            .AsNoTracking()
            .Where(w =>
                w.EmployeeId == emp.Id &&
                w.WorkDate >= startDate &&
                w.WorkDate <= endDate)
            .OrderBy(w => w.WorkDate)
            .ThenBy(w => w.Shift.StartTime)
            .ToListAsync();

        return ServiceResult<IReadOnlyList<WorkScheduleDto>>.Ok(
            items.Select(ToDto).ToList());
    }

    // --- Kiểm tra trùng lịch và nghỉ phép ---

    async Task<string?> CheckScheduleConflictAsync(
        int employeeId,
        DateOnly workDate,
        Shift shift,
        int? excludeScheduleId,
        WorkScheduleStatus nextStatus = WorkScheduleStatus.Scheduled)
    {
        if (nextStatus == WorkScheduleStatus.Scheduled)
        {
            var approvedLeave = await db.LeaveRequests
                .AsNoTracking()
                .AnyAsync(x =>
                    x.EmployeeId == employeeId &&
                    x.Status == LeaveStatus.Approved &&
                    x.StartDate <= workDate &&
                    x.EndDate >= workDate);

            if (approvedLeave)
            {
                return $"Nhân viên đã được duyệt nghỉ phép " +
                       $"vào ngày {workDate:dd/MM/yyyy}. " +
                       "Không thể phân ca.";
            }
        }

        var duplicate = await db.WorkSchedules
            .AsNoTracking()
            .AnyAsync(w =>
                w.Id != excludeScheduleId &&
                w.EmployeeId == employeeId &&
                w.WorkDate == workDate &&
                w.ShiftId == shift.Id);

        if (duplicate)
        {
            return $"Nhân viên đã được phân ca \"{shift.Name}\" " +
                   $"vào ngày {workDate:dd/MM/yyyy}.";
        }

        var minDate = workDate.AddDays(-1);
        var maxDate = workDate.AddDays(1);

        var existing = await db.WorkSchedules
            .AsNoTracking()
            .Include(w => w.Shift)
            .Where(w =>
                w.Id != excludeScheduleId &&
                w.EmployeeId == employeeId &&
                w.Status != WorkScheduleStatus.Cancelled &&
                w.WorkDate >= minDate &&
                w.WorkDate <= maxDate)
            .ToListAsync();

        var candidate = GetInterval(
            workDate,
            shift.StartTime,
            shift.EndTime);

        foreach (var other in existing)
        {
            var otherInterval = GetInterval(
                other.WorkDate,
                other.Shift.StartTime,
                other.Shift.EndTime);

            if (Overlaps(candidate, otherInterval))
            {
                var overnightTag = other.Shift.IsOvernight
                    ? " (qua đêm)"
                    : "";

                return $"Ca bị chồng giờ với ca " +
                       $"\"{other.Shift.Name}\"{overnightTag} " +
                       $"({other.Shift.StartTime:HH:mm}–" +
                       $"{other.Shift.EndTime:HH:mm}, " +
                       $"ngày {other.WorkDate:dd/MM/yyyy}).";
            }
        }

        return null;
    }

    // --- Tạo lịch làm việc ---

    public async Task<ServiceResult<WorkScheduleDto>> CreateScheduleAsync(
        WorkScheduleCreateRequest req)
    {
        var employee = await db.Employees
            .AsNoTracking()
            .Include(e => e.User)
            .FirstOrDefaultAsync(e => e.Id == req.EmployeeId);

        if (employee is null)
        {
            return ServiceResult<WorkScheduleDto>.Fail(
                404,
                "Không tìm thấy nhân viên.");
        }

        if (employee.User.Status != UserStatus.Active)
        {
            return ServiceResult<WorkScheduleDto>.Fail(
                400,
                "Chỉ có thể phân lịch cho nhân viên đang hoạt động.");
        }

        var shift = await db.Shifts
            .AsNoTracking()
            .FirstOrDefaultAsync(s => s.Id == req.ShiftId);

        if (shift is null)
        {
            return ServiceResult<WorkScheduleDto>.Fail(
                404,
                "Không tìm thấy ca làm.");
        }

        if (!shift.IsActive)
        {
            return ServiceResult<WorkScheduleDto>.Fail(
                400,
                "Ca làm này đang tạm ngưng sử dụng.");
        }

        var location = await db.WorkLocations
            .AsNoTracking()
            .FirstOrDefaultAsync(l =>
                l.Id == req.WorkLocationId);

        if (location is null)
        {
            return ServiceResult<WorkScheduleDto>.Fail(
                404,
                "Không tìm thấy địa điểm làm việc.");
        }

        if (!location.IsActive)
        {
            return ServiceResult<WorkScheduleDto>.Fail(
                400,
                "Địa điểm làm việc này đang tạm ngưng sử dụng.");
        }

        var conflict = await CheckScheduleConflictAsync(
            req.EmployeeId,
            req.WorkDate,
            shift,
            null);

        if (conflict is not null)
        {
            return ServiceResult<WorkScheduleDto>.Fail(
                409,
                conflict);
        }

        var schedule = new WorkSchedule
        {
            EmployeeId = req.EmployeeId,
            ShiftId = req.ShiftId,
            WorkLocationId = req.WorkLocationId,
            WorkDate = req.WorkDate,
            Status = WorkScheduleStatus.Scheduled,
            Note = string.IsNullOrWhiteSpace(req.Note)
                ? null
                : req.Note.Trim(),
            CreatedAt = DateTime.UtcNow
        };

        db.WorkSchedules.Add(schedule);

        try
        {
            await db.SaveChangesAsync();
        }
        catch (DbUpdateException)
        {
            return ServiceResult<WorkScheduleDto>.Fail(
                409,
                "Lịch làm việc bị trùng ca trong cùng ngày.");
        }

        var created = await FullSchedules
            .AsNoTracking()
            .FirstAsync(w => w.Id == schedule.Id);

        return ServiceResult<WorkScheduleDto>.Created(
            ToDto(created));
    }

    // --- Cập nhật lịch làm việc ---

    public async Task<ServiceResult<WorkScheduleDto>> UpdateScheduleAsync(
        int id,
        WorkScheduleUpdateRequest req)
    {
        var schedule = await db.WorkSchedules.FindAsync(id);

        if (schedule is null)
        {
            return ServiceResult<WorkScheduleDto>.Fail(
                404,
                "Không tìm thấy lịch làm việc.");
        }

        var nextStatus = schedule.Status;

        if (!string.IsNullOrWhiteSpace(req.Status))
        {
            if (!Enum.TryParse<WorkScheduleStatus>(
                    req.Status,
                    true,
                    out var parsed)
                || !Enum.IsDefined(parsed))
            {
                return ServiceResult<WorkScheduleDto>.Fail(
                    400,
                    "Trạng thái lịch làm việc không hợp lệ.");
            }

            nextStatus = parsed;
        }

        var employee = await db.Employees
            .AsNoTracking()
            .Include(e => e.User)
            .FirstOrDefaultAsync(e => e.Id == req.EmployeeId);

        if (employee is null)
        {
            return ServiceResult<WorkScheduleDto>.Fail(
                404,
                "Không tìm thấy nhân viên.");
        }

        if (employee.User.Status != UserStatus.Active)
        {
            return ServiceResult<WorkScheduleDto>.Fail(
                400,
                "Chỉ có thể phân lịch cho nhân viên đang hoạt động.");
        }

        var shift = await db.Shifts
            .AsNoTracking()
            .FirstOrDefaultAsync(s => s.Id == req.ShiftId);

        if (shift is null)
        {
            return ServiceResult<WorkScheduleDto>.Fail(
                404,
                "Không tìm thấy ca làm.");
        }

        if (!shift.IsActive && shift.Id != schedule.ShiftId)
        {
            return ServiceResult<WorkScheduleDto>.Fail(
                400,
                "Ca làm này đang tạm ngưng sử dụng.");
        }

        var location = await db.WorkLocations
            .AsNoTracking()
            .FirstOrDefaultAsync(l =>
                l.Id == req.WorkLocationId);

        if (location is null)
        {
            return ServiceResult<WorkScheduleDto>.Fail(
                404,
                "Không tìm thấy địa điểm làm việc.");
        }

        if (!location.IsActive &&
            location.Id != schedule.WorkLocationId)
        {
            return ServiceResult<WorkScheduleDto>.Fail(
                400,
                "Địa điểm làm việc này đang tạm ngưng sử dụng.");
        }

        if (nextStatus != WorkScheduleStatus.Cancelled)
        {
            var conflict = await CheckScheduleConflictAsync(
                req.EmployeeId,
                req.WorkDate,
                shift,
                id,
                nextStatus);

            if (conflict is not null)
            {
                return ServiceResult<WorkScheduleDto>.Fail(
                    409,
                    conflict);
            }
        }
        else
        {
            var duplicate = await db.WorkSchedules
                .AsNoTracking()
                .AnyAsync(w =>
                    w.Id != id &&
                    w.EmployeeId == req.EmployeeId &&
                    w.WorkDate == req.WorkDate &&
                    w.ShiftId == req.ShiftId);

            if (duplicate)
            {
                return ServiceResult<WorkScheduleDto>.Fail(
                    409,
                    $"Nhân viên đã có lịch cho ca " +
                    $"\"{shift.Name}\" vào ngày " +
                    $"{req.WorkDate:dd/MM/yyyy}.");
            }
        }

        schedule.EmployeeId = req.EmployeeId;
        schedule.ShiftId = req.ShiftId;
        schedule.WorkLocationId = req.WorkLocationId;
        schedule.WorkDate = req.WorkDate;
        schedule.Status = nextStatus;

        schedule.Note = string.IsNullOrWhiteSpace(req.Note)
            ? null
            : req.Note.Trim();

        schedule.UpdatedAt = DateTime.UtcNow;

        try
        {
            await db.SaveChangesAsync();
        }
        catch (DbUpdateException)
        {
            return ServiceResult<WorkScheduleDto>.Fail(
                409,
                "Lịch làm việc bị trùng ca trong cùng ngày.");
        }

        var updated = await FullSchedules
            .AsNoTracking()
            .FirstAsync(w => w.Id == schedule.Id);

        return ServiceResult<WorkScheduleDto>.Ok(
            ToDto(updated));
    }

    // --- Xóa lịch làm việc ---

    public async Task<ServiceResult<object>> DeleteScheduleAsync(int id)
    {
        var schedule = await db.WorkSchedules.FindAsync(id);

        if (schedule is null)
        {
            return ServiceResult<object>.Fail(
                404,
                "Không tìm thấy lịch làm việc.");
        }

        db.WorkSchedules.Remove(schedule);

        try
        {
            await db.SaveChangesAsync();
        }
        catch (DbUpdateException)
        {
            return ServiceResult<object>.Fail(
                409,
                "Không thể xóa lịch làm việc vì đã có dữ liệu liên quan.");
        }

        return ServiceResult<object>.NoContent();
    }
}