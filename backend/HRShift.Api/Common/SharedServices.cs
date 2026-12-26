namespace HRShift.Api.Common;
// Interface dùng chéo (mục B3). Bản giả: chủ cụm viết bản thật rồi đổi dòng đăng ký trong Program.cs.
public record ScheduleSummary(DateOnly Date, string ShiftName, TimeOnly Start, TimeOnly End);
public record LeaveSummary(decimal RemainingDays, int PendingRequests);
public record PayslipSummary(int Month, int Year, decimal NetPay);
public interface INotificationService { Task SendAsync(int userId, string title, string message); }
public interface IScheduleQueryService { Task<IReadOnlyList<ScheduleSummary>> GetUpcomingAsync(int employeeId, int days); }
public interface ILeaveQueryService { Task<LeaveSummary> GetSummaryAsync(int employeeId); }
public interface IPayslipQueryService { Task<PayslipSummary?> GetLatestAsync(int employeeId); }
public class FakeNotificationService(ILogger<FakeNotificationService> log) : INotificationService
{
    public Task SendAsync(int userId, string title, string message) { log.LogInformation("Thông báo giả cho {Id}: {Title}", userId, title); return Task.CompletedTask; }
}
public class FakeScheduleQueryService : IScheduleQueryService
{
    public Task<IReadOnlyList<ScheduleSummary>> GetUpcomingAsync(int employeeId, int days) =>
        Task.FromResult<IReadOnlyList<ScheduleSummary>>([new(DateOnly.FromDateTime(DateTime.Today), "Ca sáng", new(8, 0), new(12, 0))]);
}
public class FakeLeaveQueryService : ILeaveQueryService { public Task<LeaveSummary> GetSummaryAsync(int employeeId) => Task.FromResult(new LeaveSummary(12, 0)); }
public class FakePayslipQueryService : IPayslipQueryService { public Task<PayslipSummary?> GetLatestAsync(int employeeId) => Task.FromResult<PayslipSummary?>(null); }
