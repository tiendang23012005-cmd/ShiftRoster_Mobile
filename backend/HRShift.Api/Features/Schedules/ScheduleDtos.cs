using System.ComponentModel.DataAnnotations;

namespace HRShift.Api.Features.Schedules;

public record ShiftUpsertRequest(
    [Required(ErrorMessage = "Tên ca làm không được để trống."), StringLength(100)] string Name,
    [Required] TimeOnly StartTime,
    [Required] TimeOnly EndTime,
    bool IsActive = true);

public record ShiftDto(
    int Id,
    string Name,
    TimeOnly StartTime,
    TimeOnly EndTime,
    bool IsOvernight,
    bool IsActive,
    DateTime CreatedAt);

public record WorkLocationUpsertRequest(
    [Required(ErrorMessage = "Tên địa điểm không được để trống."), StringLength(150)] string Name,
    [StringLength(250)] string? Address,
    [Range(-90, 90, ErrorMessage = "Vĩ độ phải nằm trong khoảng -90 đến 90.")] double Latitude,
    [Range(-180, 180, ErrorMessage = "Kinh độ phải nằm trong khoảng -180 đến 180.")] double Longitude,
    [Range(1, 50000, ErrorMessage = "Bán kính phải lớn hơn 0 và tối đa 50000 mét.")] int RadiusMeters,
    bool IsActive = true);

public record WorkLocationDto(
    int Id,
    string Name,
    string? Address,
    double Latitude,
    double Longitude,
    int RadiusMeters,
    bool IsActive,
    DateTime CreatedAt);

public record WorkScheduleCreateRequest(
    [Range(1, int.MaxValue)] int EmployeeId,
    [Range(1, int.MaxValue)] int ShiftId,
    [Range(1, int.MaxValue)] int WorkLocationId,
    [Required] DateOnly WorkDate,
    [StringLength(300)] string? Note);

public record WorkScheduleUpdateRequest(
    [Range(1, int.MaxValue)] int EmployeeId,
    [Range(1, int.MaxValue)] int ShiftId,
    [Range(1, int.MaxValue)] int WorkLocationId,
    [Required] DateOnly WorkDate,
    string? Status,
    [StringLength(300)] string? Note);

public record WorkScheduleDto(
    int Id,
    int EmployeeId,
    string EmployeeCode,
    string EmployeeName,
    string? DepartmentName,
    int ShiftId,
    string ShiftName,
    TimeOnly StartTime,
    TimeOnly EndTime,
    bool IsOvernight,
    int WorkLocationId,
    string WorkLocationName,
    string? WorkLocationAddress,
    DateOnly WorkDate,
    string Status,
    string? Note,
    DateTime CreatedAt,
    DateTime? UpdatedAt);

public record EmployeeOptionDto(
    int EmployeeId,
    string EmployeeCode,
    string FullName,
    string? DepartmentName);

