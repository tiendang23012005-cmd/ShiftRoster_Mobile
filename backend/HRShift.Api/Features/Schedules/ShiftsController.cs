using HRShift.Api.Contracts;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace HRShift.Api.Features.Schedules;

[ApiController, Route("api/shifts"), Authorize(Roles = "HR,Admin")]
public class ShiftsController(ScheduleService service) : ControllerBase
{
    [HttpGet]
    public Task<Paged<ShiftDto>> List(bool? isActive, int page = 1, int pageSize = 20)
        => service.ListShiftsAsync(isActive, page, pageSize);

    [HttpGet("{id:int}")]
    public async Task<IActionResult> Get(int id) => ToResponse(await service.GetShiftAsync(id));

    [HttpPost]
    public async Task<IActionResult> Create(ShiftUpsertRequest req) => ToResponse(await service.CreateShiftAsync(req));

    [HttpPut("{id:int}")]
    public async Task<IActionResult> Update(int id, ShiftUpsertRequest req) => ToResponse(await service.UpdateShiftAsync(id, req));

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id) => ToResponse(await service.DeleteShiftAsync(id));

    IActionResult ToResponse<T>(ServiceResult<T> r) => r.StatusCode switch
    {
        200 => Ok(r.Data),
        201 => StatusCode(201, r.Data),
        204 => NoContent(),
        _ => StatusCode(r.StatusCode, new { message = r.Error })
    };
}

