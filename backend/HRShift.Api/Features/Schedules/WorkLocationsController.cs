using HRShift.Api.Contracts;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace HRShift.Api.Features.Schedules;

[ApiController, Route("api/work-locations"), Authorize(Roles = "HR,Admin")]
public class WorkLocationsController(ScheduleService service) : ControllerBase
{
    [HttpGet]
    public Task<Paged<WorkLocationDto>> List(bool? isActive, int page = 1, int pageSize = 20)
        => service.ListLocationsAsync(isActive, page, pageSize);

    [HttpGet("{id:int}")]
    public async Task<IActionResult> Get(int id) => ToResponse(await service.GetLocationAsync(id));

    [HttpPost]
    public async Task<IActionResult> Create(WorkLocationUpsertRequest req) => ToResponse(await service.CreateLocationAsync(req));

    [HttpPut("{id:int}")]
    public async Task<IActionResult> Update(int id, WorkLocationUpsertRequest req) => ToResponse(await service.UpdateLocationAsync(id, req));

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id) => ToResponse(await service.DeleteLocationAsync(id));

    IActionResult ToResponse<T>(ServiceResult<T> r) => r.StatusCode switch
    {
        200 => Ok(r.Data),
        201 => StatusCode(201, r.Data),
        204 => NoContent(),
        _ => StatusCode(r.StatusCode, new { message = r.Error })
    };
}

