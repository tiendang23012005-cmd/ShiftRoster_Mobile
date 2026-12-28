using Microsoft.EntityFrameworkCore;

namespace HRShift.Api.Data;

public class AppDbContext(DbContextOptions<AppDbContext> o) : DbContext(o)
{
    public DbSet<User> Users => Set<User>();
    public DbSet<Employee> Employees => Set<Employee>();
    public DbSet<Department> Departments => Set<Department>();
    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();
    public DbSet<Shift> Shifts => Set<Shift>();
    public DbSet<WorkLocation> WorkLocations => Set<WorkLocation>();
    public DbSet<WorkSchedule> WorkSchedules => Set<WorkSchedule>();

    public DbSet<LeaveRequest> LeaveRequests => Set<LeaveRequest>();
    public DbSet<LeaveBalance> LeaveBalances => Set<LeaveBalance>();
    public DbSet<Notification> Notifications => Set<Notification>();

    protected override void OnModelCreating(ModelBuilder b)
    {
        b.Entity<User>(e =>
        {
            e.Property(x => x.Email).HasMaxLength(200);
            e.HasIndex(x => x.Email).IsUnique();

            e.Property(x => x.Role)
                .HasConversion<string>()
                .HasMaxLength(20);

            e.Property(x => x.Status)
                .HasConversion<string>()
                .HasMaxLength(20);
        });

        b.Entity<Employee>(e =>
        {
            e.Property(x => x.EmployeeCode).HasMaxLength(20);
            e.HasIndex(x => x.EmployeeCode).IsUnique();

            e.Property(x => x.FullName).HasMaxLength(100);
            e.Property(x => x.Phone).HasMaxLength(20);
            e.Property(x => x.Address).HasMaxLength(250);
            e.Property(x => x.Position).HasMaxLength(100);

            e.HasOne(x => x.User)
                .WithOne(u => u.Employee)
                .HasForeignKey<Employee>(x => x.UserId)
                .OnDelete(DeleteBehavior.Restrict);

            e.HasOne(x => x.Department)
                .WithMany()
                .HasForeignKey(x => x.DepartmentId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        b.Entity<Department>()
            .Property(x => x.Name)
            .HasMaxLength(100);

        b.Entity<RefreshToken>(e =>
        {
            e.Property(x => x.TokenHash).HasMaxLength(100);
            e.HasIndex(x => x.TokenHash).IsUnique();

            e.HasOne(x => x.User)
                .WithMany()
                .HasForeignKey(x => x.UserId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        b.Entity<Shift>(e =>
        {
            e.Property(x => x.Name).HasMaxLength(100);
        });

        b.Entity<WorkLocation>(e =>
        {
            e.Property(x => x.Name).HasMaxLength(150);
            e.Property(x => x.Address).HasMaxLength(250);
        });

        b.Entity<WorkSchedule>(e =>
        {
            e.Property(x => x.Status)
                .HasConversion<string>()
                .HasMaxLength(20);

            e.Property(x => x.Note).HasMaxLength(300);

            e.HasIndex(x => new
            {
                x.EmployeeId,
                x.WorkDate,
                x.ShiftId
            }).IsUnique();

            e.HasOne(x => x.Employee)
                .WithMany()
                .HasForeignKey(x => x.EmployeeId)
                .OnDelete(DeleteBehavior.Restrict);

            e.HasOne(x => x.Shift)
                .WithMany()
                .HasForeignKey(x => x.ShiftId)
                .OnDelete(DeleteBehavior.Restrict);

            e.HasOne(x => x.WorkLocation)
                .WithMany()
                .HasForeignKey(x => x.WorkLocationId)
                .OnDelete(DeleteBehavior.Restrict);
        });

        b.Entity<LeaveRequest>(e =>
        {
            e.Property(x => x.LeaveType)
                .HasConversion<string>()
                .HasMaxLength(20);

            e.Property(x => x.Status)
                .HasConversion<string>()
                .HasMaxLength(20);

            e.Property(x => x.Reason)
                .HasMaxLength(500)
                .IsRequired();

            e.Property(x => x.RejectionReason)
                .HasMaxLength(500);

            e.Property(x => x.RowVersion)
                .IsRowVersion();

            e.HasIndex(x => new
            {
                x.EmployeeId,
                x.StartDate,
                x.EndDate
            });

            e.HasIndex(x => x.Status);

            e.HasOne(x => x.Employee)
                .WithMany()
                .HasForeignKey(x => x.EmployeeId)
                .OnDelete(DeleteBehavior.Restrict);

            e.HasOne(x => x.ReviewedBy)
                .WithMany()
                .HasForeignKey(x => x.ReviewedById)
                .OnDelete(DeleteBehavior.Restrict);

            e.ToTable(t =>
            {
                t.HasCheckConstraint(
                    "CK_LeaveRequests_DateRange",
                    "[EndDate] >= [StartDate]");

                t.HasCheckConstraint(
                    "CK_LeaveRequests_TotalDays",
                    "[TotalDays] > 0");

                t.HasCheckConstraint(
                    "CK_LeaveRequests_RejectionReason",
                    "[Status] <> 'Rejected' OR " +
                    "([RejectionReason] IS NOT NULL AND " +
                    "LEN(LTRIM(RTRIM([RejectionReason]))) > 0)");
            });
        });

        b.Entity<LeaveBalance>(e =>
        {
            e.Property(x => x.RowVersion)
                .IsRowVersion();

            e.Ignore(x => x.RemainingDays);

            e.HasIndex(x => new
            {
                x.EmployeeId,
                x.Year
            }).IsUnique();

            e.HasOne(x => x.Employee)
                .WithMany()
                .HasForeignKey(x => x.EmployeeId)
                .OnDelete(DeleteBehavior.Restrict);

            e.ToTable(t =>
            {
                t.HasCheckConstraint(
                    "CK_LeaveBalances_TotalDays",
                    "[TotalDays] >= 0");

                t.HasCheckConstraint(
                    "CK_LeaveBalances_UsedDays",
                    "[UsedDays] >= 0 AND [UsedDays] <= [TotalDays]");
            });
        });

        b.Entity<Notification>(e =>
        {
            e.Property(x => x.Title)
                .HasMaxLength(150)
                .IsRequired();

            e.Property(x => x.Message)
                .HasMaxLength(1000)
                .IsRequired();

            e.HasIndex(x => new
            {
                x.UserId,
                x.IsRead,
                x.CreatedAt
            });

            e.HasOne(x => x.User)
                .WithMany()
                .HasForeignKey(x => x.UserId)
                .OnDelete(DeleteBehavior.Restrict);

            e.HasOne(x => x.LeaveRequest)
                .WithMany()
                .HasForeignKey(x => x.LeaveRequestId)
                .OnDelete(DeleteBehavior.Restrict);
        });
    }
}