using HRShift.Api.Common;
using HRShift.Api.Data;
using Microsoft.EntityFrameworkCore;

namespace HRShift.Api.Features.Schedules;

public class ScheduleQueryService(AppDbContext db) : IScheduleQueryService
{
    public async Task<IReadOnlyList<ScheduleSummary>> GetUpcomingAsync(int employeeId, int days)
    {
        var from = DateOnly.FromDateTime(DateTime.Today);
        var to = from.AddDays(Math.Clamp(days, 0, 90));

        return await db.WorkSchedules
            .AsNoTracking()
            .Where(w => w.EmployeeId == employeeId
                        && w.Status == WorkScheduleStatus.Scheduled
                        && w.WorkDate >= from
                        && w.WorkDate <= to)
            .OrderBy(w => w.WorkDate)
            .ThenBy(w => w.Shift.StartTime)
            .Select(w => new ScheduleSummary(w.WorkDate, w.Shift.Name, w.Shift.StartTime, w.Shift.EndTime))
            .ToListAsync();
    }
}

