using System.Text;
using HRShift.Api.Common;
using HRShift.Api.Data;
using HRShift.Api.Features.Auth;
using HRShift.Api.Features.Schedules;
using HRShift.Api.Features.Leaves;
using HRShift.Api.Features.Notifications;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;

var builder = WebApplication.CreateBuilder(args);
var cfg = builder.Configuration;
var key = cfg["Jwt:Key"];
if (string.IsNullOrEmpty(key) || key.Length < 32) throw new InvalidOperationException("Thiếu Jwt:Key (chạy setup.bat).");

builder.Services.AddDbContext<AppDbContext>(o => o.UseSqlServer(cfg.GetConnectionString("Default")));
builder.Services.AddControllers();
builder.Services.AddSingleton<TokenService>();
builder.Services.AddSingleton<IPasswordHasher<User>, PasswordHasher<User>>();
builder.Services.AddScoped<INotificationService, NotificationService>();
builder.Services.AddScoped<ScheduleService>();
builder.Services.AddScoped<IScheduleQueryService, ScheduleQueryService>();
builder.Services.AddScoped<ILeaveQueryService, LeaveQueryService>();
builder.Services.AddScoped<IPayslipQueryService, FakePayslipQueryService>();
builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme).AddJwtBearer(o =>
{
    o.MapInboundClaims = false;
    o.TokenValidationParameters = new TokenValidationParameters
    {
        ValidIssuer = "hrshift", ValidAudience = "hrshift", RoleClaimType = "role", NameClaimType = "sub",
        IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(key)), ClockSkew = TimeSpan.FromSeconds(30)
    };
    // Khóa tài khoản / đổi vai trò có hiệu lực ngay
    o.Events = new JwtBearerEvents { OnTokenValidated = async c =>
    {
        var db = c.HttpContext.RequestServices.GetRequiredService<AppDbContext>();
        var id = int.Parse(c.Principal!.FindFirst("sub")!.Value);
        var u = await db.Users.FindAsync(id);
        if (u is null || u.Status != UserStatus.Active || u.Role.ToString() != c.Principal.FindFirst("role")?.Value) c.Fail("Phiên không còn hợp lệ");
    } };
});
builder.Services.AddAuthorization();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(o =>
{
    o.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme { Type = SecuritySchemeType.Http, Scheme = "bearer", BearerFormat = "JWT" });
    o.AddSecurityRequirement(new OpenApiSecurityRequirement { [new OpenApiSecurityScheme { Reference = new OpenApiReference { Type = ReferenceType.SecurityScheme, Id = "Bearer" } }] = Array.Empty<string>() });
});

var app = builder.Build();
if (app.Environment.IsDevelopment())
{
    using var scope = app.Services.CreateScope();
    var sp = scope.ServiceProvider;
    var db = sp.GetRequiredService<AppDbContext>();
    await db.Database.MigrateAsync();
    await Seed.RunAsync(db, cfg, sp.GetRequiredService<IPasswordHasher<User>>());
    app.UseSwagger();
    app.UseSwaggerUI();
}
app.UseAuthentication();
app.UseAuthorization();
app.MapControllers();
app.Run();
