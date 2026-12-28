using System.Data;
using HRShift.Api.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace HRShift.Api.Features.Leaves;

[ApiController]
[Route("api/leaves")]
[Authorize]
public class LeavesController(AppDbContext db) : ControllerBase
{
    private int UserId => int.Parse(User.FindFirst("sub")!.Value);

    private static DateOnly Today =>
        DateOnly.FromDateTime(DateTime.UtcNow.AddHours(7));

    private IQueryable<LeaveRequest> LeaveQuery()
    {
        return db.LeaveRequests
            .AsNoTracking()
            .Include(x => x.Employee)
                .ThenInclude(x => x.Department)
            .Include(x => x.Employee)
                .ThenInclude(x => x.User)
            .Include(x => x.ReviewedBy)
                .ThenInclude(x => x!.Employee);
    }

    private static LeaveRequestDto ToDto(LeaveRequest leave)
    {
        return new LeaveRequestDto(
            leave.Id,
            leave.EmployeeId,
            leave.Employee.EmployeeCode,
            leave.Employee.FullName,
            leave.Employee.Department?.Name,
            leave.Employee.Position,
            leave.LeaveType.ToString(),
            leave.StartDate,
            leave.EndDate,
            leave.TotalDays,
            leave.Reason,
            leave.Status.ToString(),
            leave.ReviewedById,
            leave.ReviewedBy?.Employee?.FullName
                ?? leave.ReviewedBy?.Email,
            leave.RejectionReason,
            DateTime.SpecifyKind(leave.CreatedAt, DateTimeKind.Utc),
            leave.ReviewedAt.HasValue
                ? DateTime.SpecifyKind(
                    leave.ReviewedAt.Value, DateTimeKind.Utc)
                : null,
            leave.CancelledAt.HasValue
                ? DateTime.SpecifyKind(
                    leave.CancelledAt.Value, DateTimeKind.Utc)
                : null
        );
    }

    private bool CanReview(LeaveRequest leave)
    {
        if (leave.Employee.UserId == UserId)
            return false;

        return
            (User.IsInRole("HR") &&
             leave.Employee.User.Role == UserRole.Employee)
            ||
            (User.IsInRole("Admin") &&
             leave.Employee.User.Role == UserRole.HR);
    }

    private static Dictionary<int, int> CalculateDaysByYear(
        DateOnly startDate,
        DateOnly endDate)
    {
        var result = new Dictionary<int, int>();

        for (int year = startDate.Year; year <= endDate.Year; year++)
        {
            var start = year == startDate.Year
                ? startDate
                : new DateOnly(year, 1, 1);

            var end = year == endDate.Year
                ? endDate
                : new DateOnly(year, 12, 31);

            result[year] = end.DayNumber - start.DayNumber + 1;
        }

        return result;
    }

    private async Task<string?> CheckBalanceAsync(
        int employeeId,
        DateOnly startDate,
        DateOnly endDate,
        bool deduct)
    {
        var daysByYear = CalculateDaysByYear(startDate, endDate);

        var balances = await db.LeaveBalances
            .Where(x => x.EmployeeId == employeeId
                && x.Year >= startDate.Year
                && x.Year <= endDate.Year)
            .ToDictionaryAsync(x => x.Year);

        foreach (var item in daysByYear)
        {
            if (!balances.TryGetValue(item.Key, out var balance))
            {
                return $"Chưa có số dư phép năm {item.Key}.";
            }

            if (balance.RemainingDays < item.Value)
            {
                return $"Không đủ ngày phép năm {item.Key}. " +
                       $"Còn {balance.RemainingDays} ngày, " +
                       $"yêu cầu {item.Value} ngày.";
            }
        }

        if (deduct)
        {
            foreach (var item in daysByYear)
            {
                balances[item.Key].UsedDays += item.Value;
            }
        }

        return null;
    }

    private void AddNotification(
        int userId,
        int leaveRequestId,
        string title,
        string message)
    {
        db.Notifications.Add(new Notification
        {
            UserId = userId,
            LeaveRequestId = leaveRequestId,
            Title = title,
            Message = message,
            IsRead = false,
            CreatedAt = DateTime.UtcNow
        });
    }

    [HttpGet("me")]
    [Authorize(Roles = "Employee,HR")]
    public async Task<IActionResult> GetMyLeaves()
    {
        var leaves = await LeaveQuery()
            .Where(x => x.Employee.UserId == UserId)
            .OrderByDescending(x => x.CreatedAt)
            .ToListAsync();

        return Ok(leaves.Select(ToDto));
    }

    [HttpGet("balance")]
    [Authorize(Roles = "Employee,HR")]
    public async Task<IActionResult> GetBalance(
        [FromQuery] int? year)
    {
        int selectedYear = year ?? Today.Year;

        if (selectedYear < 1 || selectedYear > 9999)
        {
            return BadRequest(new
            {
                message = "Năm không hợp lệ."
            });
        }

        var balance = await db.LeaveBalances
            .AsNoTracking()
            .FirstOrDefaultAsync(x =>
                x.Employee.UserId == UserId &&
                x.Year == selectedYear);

        if (balance == null)
        {
            return NotFound(new
            {
                message = $"Chưa có số dư phép năm {selectedYear}."
            });
        }

        return Ok(new LeaveBalanceDto(
            balance.EmployeeId,
            balance.Year,
            balance.TotalDays,
            balance.UsedDays,
            balance.RemainingDays
        ));
    }

    [HttpGet]
    [Authorize(Roles = "HR,Admin")]
    public async Task<IActionResult> GetAllLeaves(
        [FromQuery] string? status)
    {
        var query = LeaveQuery()
            .Where(x => x.Employee.UserId != UserId);

        if (User.IsInRole("HR"))
        {
            query = query.Where(x =>
                x.Employee.User.Role == UserRole.Employee);
        }
        else
        {
            query = query.Where(x =>
                x.Employee.User.Role == UserRole.HR);
        }

        if (!string.IsNullOrWhiteSpace(status))
        {
            if (!Enum.TryParse<LeaveStatus>(
                    status, true, out var leaveStatus)
                || !Enum.IsDefined(leaveStatus))
            {
                return BadRequest(new
                {
                    message = "Trạng thái không hợp lệ."
                });
            }

            query = query.Where(x => x.Status == leaveStatus);
        }

        var leaves = await query
            .OrderBy(x => x.Status == LeaveStatus.Pending ? 0 : 1)
            .ThenByDescending(x => x.CreatedAt)
            .ToListAsync();

        return Ok(leaves.Select(ToDto));
    }

    [HttpGet("{id:int}")]
    public async Task<IActionResult> GetById(int id)
    {
        var leave = await LeaveQuery()
            .FirstOrDefaultAsync(x => x.Id == id);

        if (leave == null)
        {
            return NotFound(new
            {
                message = "Không tìm thấy đơn nghỉ phép."
            });
        }

        if (leave.Employee.UserId != UserId && !CanReview(leave))
        {
            return StatusCode(403, new
            {
                message = "Bạn không có quyền xem đơn này."
            });
        }

        return Ok(ToDto(leave));
    }

    [HttpPost]
    [Authorize(Roles = "Employee,HR")]
    public async Task<IActionResult> Create(
        [FromBody] CreateLeaveRequest request)
    {
        if (!request.StartDate.HasValue ||
            !request.EndDate.HasValue)
        {
            return BadRequest(new
            {
                message = "Vui lòng chọn đầy đủ ngày nghỉ."
            });
        }

        var startDate = request.StartDate.Value;
        var endDate = request.EndDate.Value;

        if (startDate < Today)
        {
            return BadRequest(new
            {
                message = "Ngày bắt đầu không được trước ngày hiện tại."
            });
        }

        if (endDate < startDate)
        {
            return BadRequest(new
            {
                message = "Ngày kết thúc phải từ ngày bắt đầu trở đi."
            });
        }

        if (!Enum.TryParse<LeaveType>(
                request.LeaveType, out var leaveType)
            || !Enum.IsDefined(leaveType))
        {
            return BadRequest(new
            {
                message = "Loại nghỉ phép không hợp lệ."
            });
        }

        if (string.IsNullOrWhiteSpace(request.Reason))
        {
            return BadRequest(new
            {
                message = "Vui lòng nhập lý do nghỉ phép."
            });
        }

        await using var transaction =
            await db.Database.BeginTransactionAsync(
                IsolationLevel.Serializable);

        var employee = await db.Employees
            .FromSqlInterpolated(
                $"SELECT * FROM [Employees] WITH (UPDLOCK, HOLDLOCK) WHERE [UserId] = {UserId}")
            .SingleOrDefaultAsync();

        if (employee == null)
        {
            return NotFound(new
            {
                message = "Không tìm thấy hồ sơ nhân viên."
            });
        }

        bool overlap = await db.LeaveRequests.AnyAsync(x =>
            x.EmployeeId == employee.Id &&
            (x.Status == LeaveStatus.Pending ||
             x.Status == LeaveStatus.Approved) &&
            x.StartDate <= endDate &&
            x.EndDate >= startDate);

        if (overlap)
        {
            return BadRequest(new
            {
                message = "Khoảng ngày nghỉ bị trùng với đơn đã tồn tại."
            });
        }

        int totalDays = endDate.DayNumber -
                        startDate.DayNumber + 1;

        if (leaveType == LeaveType.Annual)
        {
            var error = await CheckBalanceAsync(
                employee.Id,
                startDate,
                endDate,
                false);

            if (error != null)
            {
                return BadRequest(new
                {
                    message = error
                });
            }
        }

        var leave = new LeaveRequest
        {
            EmployeeId = employee.Id,
            LeaveType = leaveType,
            StartDate = startDate,
            EndDate = endDate,
            TotalDays = totalDays,
            Reason = request.Reason.Trim(),
            Status = LeaveStatus.Pending,
            CreatedAt = DateTime.UtcNow
        };

        db.LeaveRequests.Add(leave);

        await db.SaveChangesAsync();
        await transaction.CommitAsync();

        return Ok(new
        {
            message = "Gửi đơn nghỉ phép thành công.",
            id = leave.Id
        });
    }

    [HttpPut("{id:int}/cancel")]
    [Authorize(Roles = "Employee,HR")]
    public async Task<IActionResult> Cancel(int id)
    {
        var leave = await db.LeaveRequests
            .Include(x => x.Employee)
            .FirstOrDefaultAsync(x => x.Id == id);

        if (leave == null)
        {
            return NotFound(new
            {
                message = "Không tìm thấy đơn nghỉ phép."
            });
        }

        if (leave.Employee.UserId != UserId)
        {
            return StatusCode(403, new
            {
                message = "Bạn chỉ được hủy đơn của mình."
            });
        }

        if (leave.Status != LeaveStatus.Pending)
        {
            return BadRequest(new
            {
                message = "Chỉ được hủy đơn đang chờ duyệt."
            });
        }

        leave.Status = LeaveStatus.Cancelled;
        leave.CancelledAt = DateTime.UtcNow;

        try
        {
            await db.SaveChangesAsync();

            return Ok(new
            {
                message = "Hủy đơn nghỉ phép thành công."
            });
        }
        catch (DbUpdateConcurrencyException)
        {
            return Conflict(new
            {
                message = "Đơn đã được xử lý bởi người khác."
            });
        }
    }

    [HttpPut("{id:int}/approve")]
    [Authorize(Roles = "HR,Admin")]
    public async Task<IActionResult> Approve(int id)
    {
        await using var transaction =
            await db.Database.BeginTransactionAsync();

        try
        {
            var leave = await db.LeaveRequests
                .Include(x => x.Employee)
                    .ThenInclude(x => x.User)
                .FirstOrDefaultAsync(x => x.Id == id);

            if (leave == null)
            {
                return NotFound(new
                {
                    message = "Không tìm thấy đơn nghỉ phép."
                });
            }

            if (leave.Employee.UserId == UserId)
            {
                return StatusCode(403, new
                {
                    message = "Bạn không được tự duyệt đơn của mình."
                });
            }

            if (!CanReview(leave))
            {
                return StatusCode(403, new
                {
                    message = "Bạn không có quyền duyệt đơn này."
                });
            }

            if (leave.Status != LeaveStatus.Pending)
            {
                return Conflict(new
                {
                    message = "Đơn đã được xử lý trước đó."
                });
            }

            if (leave.LeaveType == LeaveType.Annual)
            {
                var error = await CheckBalanceAsync(
                    leave.EmployeeId,
                    leave.StartDate,
                    leave.EndDate,
                    true);

                if (error != null)
                {
                    return BadRequest(new
                    {
                        message = error
                    });
                }
            }

            leave.Status = LeaveStatus.Approved;
            leave.ReviewedById = UserId;
            leave.ReviewedAt = DateTime.UtcNow;

            var schedules = await db.WorkSchedules
                .Where(x =>
                    x.EmployeeId == leave.EmployeeId &&
                    x.WorkDate >= leave.StartDate &&
                    x.WorkDate <= leave.EndDate &&
                    x.Status == WorkScheduleStatus.Scheduled)
                .ToListAsync();

            foreach (var schedule in schedules)
            {
                schedule.Status = WorkScheduleStatus.OnLeave;
                schedule.UpdatedAt = DateTime.UtcNow;
            }

            AddNotification(
                leave.Employee.UserId,
                leave.Id,
                "Đơn nghỉ phép đã được duyệt",
                $"Đơn nghỉ phép từ {leave.StartDate:dd/MM/yyyy} " +
                $"đến {leave.EndDate:dd/MM/yyyy} đã được duyệt."
            );

            await db.SaveChangesAsync();
            await transaction.CommitAsync();

            return Ok(new
            {
                message = "Duyệt đơn nghỉ phép thành công.",
                updatedSchedules = schedules.Count,
                deductedDays = leave.LeaveType == LeaveType.Annual
                    ? leave.TotalDays
                    : 0
            });
        }
        catch (DbUpdateConcurrencyException)
        {
            await transaction.RollbackAsync();

            return Conflict(new
            {
                message = "Đơn hoặc số dư phép đã thay đổi. Vui lòng tải lại."
            });
        }
    }

    [HttpPut("{id:int}/reject")]
    [Authorize(Roles = "HR,Admin")]
    public async Task<IActionResult> Reject(
        int id,
        [FromBody] RejectLeaveRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.RejectionReason))
        {
            return BadRequest(new
            {
                message = "Vui lòng nhập lý do từ chối."
            });
        }

        var leave = await db.LeaveRequests
            .Include(x => x.Employee)
                .ThenInclude(x => x.User)
            .FirstOrDefaultAsync(x => x.Id == id);

        if (leave == null)
        {
            return NotFound(new
            {
                message = "Không tìm thấy đơn nghỉ phép."
            });
        }

        if (leave.Employee.UserId == UserId)
        {
            return StatusCode(403, new
            {
                message = "Bạn không được tự xử lý đơn của mình."
            });
        }

        if (!CanReview(leave))
        {
            return StatusCode(403, new
            {
                message = "Bạn không có quyền từ chối đơn này."
            });
        }

        if (leave.Status != LeaveStatus.Pending)
        {
            return Conflict(new
            {
                message = "Đơn đã được xử lý trước đó."
            });
        }

        leave.Status = LeaveStatus.Rejected;
        leave.ReviewedById = UserId;
        leave.ReviewedAt = DateTime.UtcNow;
        leave.RejectionReason = request.RejectionReason.Trim();

        AddNotification(
            leave.Employee.UserId,
            leave.Id,
            "Đơn nghỉ phép bị từ chối",
            $"Đơn từ {leave.StartDate:dd/MM/yyyy} " +
            $"đến {leave.EndDate:dd/MM/yyyy} bị từ chối. " +
            $"Lý do: {leave.RejectionReason}"
        );

        try
        {
            await db.SaveChangesAsync();

            return Ok(new
            {
                message = "Từ chối đơn nghỉ phép thành công."
            });
        }
        catch (DbUpdateConcurrencyException)
        {
            return Conflict(new
            {
                message = "Đơn đã được xử lý bởi người khác."
            });
        }
    }
}