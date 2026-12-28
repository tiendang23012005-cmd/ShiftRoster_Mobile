using System.ComponentModel.DataAnnotations;

namespace HRShift.Api.Features.Leaves;

public record CreateLeaveRequest(
    [Required(ErrorMessage = "Vui lòng chọn loại nghỉ phép.")]
    [RegularExpression("^(Annual|Unpaid)$",
        ErrorMessage = "Loại nghỉ phép không hợp lệ.")]
    string LeaveType,

    [Required(ErrorMessage = "Vui lòng chọn ngày bắt đầu.")]
    DateOnly? StartDate,

    [Required(ErrorMessage = "Vui lòng chọn ngày kết thúc.")]
    DateOnly? EndDate,

    [Required(ErrorMessage = "Vui lòng nhập lý do nghỉ phép.")]
    [StringLength(500, ErrorMessage = "Lý do không được vượt quá 500 ký tự.")]
    string Reason
);

public record RejectLeaveRequest(
    [Required(ErrorMessage = "Vui lòng nhập lý do từ chối.")]
    [StringLength(500, ErrorMessage = "Lý do từ chối không được vượt quá 500 ký tự.")]
    string RejectionReason
);

public record LeaveRequestDto(
    int Id,
    int EmployeeId,
    string EmployeeCode,
    string FullName,
    string? DepartmentName,
    string? Position,
    string LeaveType,
    DateOnly StartDate,
    DateOnly EndDate,
    int TotalDays,
    string Reason,
    string Status,
    int? ReviewedById,
    string? ReviewedByName,
    string? RejectionReason,
    DateTime CreatedAt,
    DateTime? ReviewedAt,
    DateTime? CancelledAt
);

public record LeaveBalanceDto(
    int EmployeeId,
    int Year,
    int TotalDays,
    int UsedDays,
    int RemainingDays
);

public record NotificationDto(
    int Id,
    string Title,
    string Message,
    int? LeaveRequestId,
    bool IsRead,
    DateTime CreatedAt
);