using HRShift.Api.Common;
using HRShift.Api.Data;
using Microsoft.EntityFrameworkCore;

namespace HRShift.Api.Features.Leaves;

public class LeaveQueryService(AppDbContext db) : ILeaveQueryService
{
    public async Task<LeaveSummary> GetSummaryAsync(int employeeId)
    {
        var currentYear = DateTime.UtcNow.AddHours(7).Year;

        var remainingDays = await db.LeaveBalances
            .AsNoTracking()
            .Where(x =>
                x.EmployeeId == employeeId &&
                x.Year == currentYear)
            .Select(x => x.TotalDays - x.UsedDays)
            .FirstOrDefaultAsync();

        var pendingRequests = await db.LeaveRequests
            .AsNoTracking()
            .CountAsync(x =>
                x.EmployeeId == employeeId &&
                x.Status == LeaveStatus.Pending);

        return new LeaveSummary(
            remainingDays,
            pendingRequests
        );
    }
}