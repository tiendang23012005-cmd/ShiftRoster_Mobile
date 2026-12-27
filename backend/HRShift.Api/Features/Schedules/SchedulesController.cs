using HRShift.Api.Contracts;
using HRShift.Api.Data;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace HRShift.Api.Features.Schedules;

[ApiController, Route("api/schedules")]
public class SchedulesController(ScheduleService service) : ControllerBase
{
    int UserId => int.Parse(User.FindFirst("sub")!.Value);

    [HttpGet, Authorize(Roles = "HR,Admin")]
    public Task<Paged<WorkScheduleDto>> List(
        DateOnly? from,
        DateOnly? to,
        int? employeeId,
        int? shiftId,
        WorkScheduleStatus? status,
        int page = 1,
        int pageSize = 50)
        => service.ListSchedulesAsync(from, to, employeeId, shiftId, status, page, pageSize);

    [HttpGet("employees"), Authorize(Roles = "HR,Admin")]
    public Task<Paged<EmployeeOptionDto>> ListEmployees(int page = 1, int pageSize = 100)
        => service.ListEmployeeOptionsAsync(page, pageSize);

    [HttpGet("me"), Authorize(Roles = "Employee,HR,Admin")]
    public async Task<IActionResult> MySchedules(DateOnly? from, DateOnly? to)
        => ToResponse(await service.GetMySchedulesAsync(UserId, from, to));

    [HttpPost, Authorize(Roles = "HR,Admin")]
    public async Task<IActionResult> Create(WorkScheduleCreateRequest req)
        => ToResponse(await service.CreateScheduleAsync(req));

    [HttpPut("{id:int}"), Authorize(Roles = "HR,Admin")]
    public async Task<IActionResult> Update(int id, WorkScheduleUpdateRequest req)
        => ToResponse(await service.UpdateScheduleAsync(id, req));

    [HttpDelete("{id:int}"), Authorize(Roles = "HR,Admin")]
    public async Task<IActionResult> Delete(int id)
        => ToResponse(await service.DeleteScheduleAsync(id));

    IActionResult ToResponse<T>(ServiceResult<T> r) => r.StatusCode switch
    {
        200 => Ok(r.Data),
        201 => StatusCode(201, r.Data),
        204 => NoContent(),
        _ => StatusCode(r.StatusCode, new { message = r.Error })
    };
}

