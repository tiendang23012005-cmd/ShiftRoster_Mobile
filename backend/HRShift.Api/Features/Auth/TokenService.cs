using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using HRShift.Api.Data;
using Microsoft.IdentityModel.Tokens;
namespace HRShift.Api.Features.Auth;
public class TokenService(IConfiguration cfg)
{
    public string Access(User u) => new JwtSecurityTokenHandler().WriteToken(new JwtSecurityToken(
        "hrshift", "hrshift",
        [new Claim("sub", u.Id.ToString()), new Claim("role", u.Role.ToString())],
        expires: DateTime.UtcNow.AddMinutes(30),
        signingCredentials: new SigningCredentials(new SymmetricSecurityKey(Encoding.UTF8.GetBytes(cfg["Jwt:Key"]!)), SecurityAlgorithms.HmacSha256)));
    public static string NewRefresh() => Convert.ToBase64String(RandomNumberGenerator.GetBytes(48));
    public static string Hash(string token) => Convert.ToBase64String(SHA256.HashData(Encoding.UTF8.GetBytes(token)));
}
