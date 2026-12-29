namespace HRShift.Api.Data;

public enum LeaveStatus
{
    Pending,
    Approved,
    Rejected,
    Cancelled
}

public enum LeaveType
{
    Annual,
    Unpaid
}

public class LeaveRequest
{
    public int Id { get; set; }

    public int EmployeeId { get; set; }

    public Employee Employee { get; set; } = null!;

    public LeaveType LeaveType { get; set; }

    public DateOnly StartDate { get; set; }

    public DateOnly EndDate { get; set; }

    public int TotalDays { get; set; }

    public string Reason { get; set; } = "";

    public LeaveStatus Status { get; set; } = LeaveStatus.Pending;

    public int? ReviewedById { get; set; }

    public User? ReviewedBy { get; set; }

    public string? RejectionReason { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public DateTime? ReviewedAt { get; set; }

    public DateTime? CancelledAt { get; set; }

    public byte[] RowVersion { get; set; } = null!;
}

public class LeaveBalance
{
    public int Id { get; set; }

    public int EmployeeId { get; set; }

    public Employee Employee { get; set; } = null!;

    public int Year { get; set; }

    public int TotalDays { get; set; }

    public int UsedDays { get; set; }

    public int RemainingDays => TotalDays - UsedDays;

    public byte[] RowVersion { get; set; } = null!;
}

public class Notification
{
    public int Id { get; set; }

    public int UserId { get; set; }

    public User User { get; set; } = null!;

    public string Title { get; set; } = "";

    public string Message { get; set; } = "";

    public int? LeaveRequestId { get; set; }

    public LeaveRequest? LeaveRequest { get; set; }

    public bool IsRead { get; set; } = false;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}