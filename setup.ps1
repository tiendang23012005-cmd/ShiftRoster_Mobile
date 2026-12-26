param([string]$SqlServer)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
function Check($what) { if ($LASTEXITCODE -ne 0) { throw "Loi o buoc: $what" } }

foreach ($c in 'dotnet','flutter') { if (-not (Get-Command $c -ErrorAction SilentlyContinue)) { throw "Chua cai $c hoac chua them vao PATH" } }
if (-not (dotnet --list-sdks | Select-String '^9\.')) { throw 'Can .NET SDK 9: https://dotnet.microsoft.com/download/dotnet/9.0' }

if (-not $SqlServer) {
  $svc = Get-Service | Where-Object { $_.Name -eq 'MSSQLSERVER' -or $_.Name -like 'MSSQL$*' } | Sort-Object { $_.Status -ne 'Running' } | Select-Object -First 1
  if ($svc) {
    if ($svc.Status -ne 'Running') { throw "SQL Server dang tat. Mo PowerShell (Admin): Start-Service '$($svc.Name)'" }
    if ($svc.Name -eq 'MSSQLSERVER') { $SqlServer = 'localhost' } else { $SqlServer = '.\' + $svc.Name.Substring(6) }
  } elseif (Get-Command sqllocaldb -ErrorAction SilentlyContinue) { $SqlServer = '(localdb)\MSSQLLocalDB' }
  else { throw 'Khong thay SQL Server. Cai ban Express hoac Developer roi chay lai.' }
}
Write-Host "SQL Server: $SqlServer"

Set-Location "$root\backend"
if (-not (Test-Path HRShift.sln)) { dotnet new sln -n HRShift; Check 'tao sln'; dotnet sln HRShift.sln add HRShift.Api; Check 'them project' }
if (-not (Test-Path "$root\.config\dotnet-tools.json")) { dotnet new tool-manifest --output ..; Check 'tool manifest'; dotnet tool install dotnet-ef --version '9.*'; Check 'cai dotnet-ef' }
else { dotnet tool restore; Check 'tool restore' }

$p = 'HRShift.Api'
$old = dotnet user-secrets list --project $p
dotnet user-secrets set 'ConnectionStrings:Default' "Server=$SqlServer;Database=ShiftRosterDB;Trusted_Connection=True;TrustServerCertificate=True" --project $p; Check 'connection string'
if (-not ($old | Select-String '^Jwt:Key')) { dotnet user-secrets set 'Jwt:Key' ([guid]::NewGuid().ToString('N') + [guid]::NewGuid().ToString('N')) --project $p; Check 'jwt key' }
if (-not ($old | Select-String '^Seed:AdminPassword')) {
  dotnet user-secrets set 'Seed:AdminEmail' 'admin@hrshift.local' --project $p; Check 'seed email'
  dotnet user-secrets set 'Seed:AdminPassword' 'HrShift@123' --project $p; Check 'seed password'
}
dotnet restore; Check 'restore'
dotnet build $p; Check 'build backend'
if (-not (Test-Path "$p\Migrations")) { dotnet ef migrations add InitialCreate --project $p; Check 'tao migration' }
dotnet ef database update --project $p; Check 'cap nhat database'

Set-Location "$root\mobile"
flutter create --org com.hrshift --platforms android --project-name hrshift_mobile .; Check 'flutter create'
$main = "$root\mobile\android\app\src\main\AndroidManifest.xml"
$xml = [IO.File]::ReadAllText($main)
if ($xml -notmatch 'android.permission.INTERNET') { [IO.File]::WriteAllText($main, $xml.Replace('<application', "<uses-permission android:name=`"android.permission.INTERNET`"/>`n    <application")) }
[IO.File]::WriteAllText("$root\mobile\android\app\src\debug\AndroidManifest.xml", @'
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET"/>
    <application android:usesCleartextTraffic="true"/>
</manifest>
'@)
flutter pub get; Check 'pub get'
Set-Location $root
Write-Host 'CAI DAT XONG. Chay run-backend.bat roi run-app.bat' -ForegroundColor Green
