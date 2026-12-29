using System.ComponentModel.DataAnnotations;

namespace HRShift.Api.Features.Profiles;

public record ProfileDto(
    int UserId,
    int EmployeeId,
    string EmployeeCode,
    string FullName,
    string Email,
    string? Phone,
    string? Address,
    string? Position,
    string? DepartmentName,
    string Role,
    string Status,
    DateTime CreatedAt
);

public record UpdateProfileRequest(
    [StringLength(20,
        ErrorMessage = "Số điện thoại không được vượt quá 20 ký tự.")]
    [RegularExpression(@"^\+?[0-9]{9,15}$",
        ErrorMessage = "Số điện thoại không hợp lệ.")]
    string? Phone,

    [StringLength(250,
        ErrorMessage = "Địa chỉ không được vượt quá 250 ký tự.")]
    string? Address
);

public record ChangePasswordRequest(
    [Required(ErrorMessage = "Vui lòng nhập mật khẩu hiện tại.")]
    string CurrentPassword,

    [Required(ErrorMessage = "Vui lòng nhập mật khẩu mới.")]
    [MinLength(8,
        ErrorMessage = "Mật khẩu mới phải có ít nhất 8 ký tự.")]
    string NewPassword,

    [Required(ErrorMessage = "Vui lòng xác nhận mật khẩu mới.")]
    string ConfirmPassword
);

public record EmployeeListDto(
    int EmployeeId,
    int UserId,
    string EmployeeCode,
    string FullName,
    string Email,
    string? Phone,
    string? Address,
    string? Position,
    string? DepartmentName,
    string Role,
    string Status
);