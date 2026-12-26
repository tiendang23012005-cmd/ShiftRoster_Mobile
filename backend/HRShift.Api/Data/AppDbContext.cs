using Microsoft.EntityFrameworkCore;
namespace HRShift.Api.Data;
public class AppDbContext(DbContextOptions<AppDbContext> o) : DbContext(o)
{
    public DbSet<User> Users => Set<User>();
    public DbSet<Employee> Employees => Set<Employee>();
    public DbSet<Department> Departments => Set<Department>();
    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();
    protected override void OnModelCreating(ModelBuilder b)
    {
        b.Entity<User>(e => {
            e.Property(x => x.Email).HasMaxLength(200); e.HasIndex(x => x.Email).IsUnique();
            e.Property(x => x.Role).HasConversion<string>().HasMaxLength(20);
            e.Property(x => x.Status).HasConversion<string>().HasMaxLength(20);
        });
        b.Entity<Employee>(e => {
            e.Property(x => x.EmployeeCode).HasMaxLength(20); e.HasIndex(x => x.EmployeeCode).IsUnique();
            e.Property(x => x.FullName).HasMaxLength(100); e.Property(x => x.Phone).HasMaxLength(20);
            e.HasOne(x => x.User).WithOne(u => u.Employee).HasForeignKey<Employee>(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
            e.HasOne(x => x.Department).WithMany().HasForeignKey(x => x.DepartmentId).OnDelete(DeleteBehavior.Restrict);
        });
        b.Entity<Department>().Property(x => x.Name).HasMaxLength(100);
        b.Entity<RefreshToken>(e => {
            e.Property(x => x.TokenHash).HasMaxLength(100); e.HasIndex(x => x.TokenHash).IsUnique();
            e.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
        });
    }
}
