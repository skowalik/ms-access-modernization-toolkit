# Security Guide for Access Modernization

> Security considerations for SLED (State, Local, Education, Department) organizations modernizing Access applications — including CJIS, FERPA, HIPAA, and FedRAMP compliance.

## Why Security Is Critical

Legacy Access databases often contain:

- **Criminal justice data** (CJIS Security Policy compliance required)
- **Child welfare records** (HIPAA, state privacy laws)
- **Student records** (FERPA)
- **Personally Identifiable Information (PII)**
- **Protected Health Information (PHI)**

An Access `.accdb` file sitting on a file share has **zero built-in security controls**. Modernizing to .NET gives you the opportunity to add proper security from the ground up.

---

## Security Comparison: Access vs. Modern .NET

| Security Control | Access Application | .NET Blazor Application |
|-----------------|-------------------|------------------------|
| **Authentication** | None or weak DB password | Windows Auth / Entra ID / MFA |
| **Authorization** | None | Role-based access control (RBAC) |
| **Audit Trail** | None | Full logging with user identity |
| **Encryption at Rest** | None | SQL Server TDE, Azure encryption |
| **Encryption in Transit** | None (file share) | TLS 1.2/1.3 mandatory |
| **Data Loss Prevention** | Copy the file = steal everything | Server-side rendering, no data download |
| **Vulnerability Management** | No patching mechanism | NuGet updates, Dependabot |
| **Access Logging** | None | ASP.NET Core middleware logging |
| **Session Management** | None (desktop app) | Server-managed with timeout |
| **CJIS Compliance** | Very difficult | Achievable with proper configuration |

---

## Authentication

### Windows Authentication (Recommended for On-Premises)

For domain-joined environments, use Negotiate/Kerberos — the same credentials users already use:

```csharp
// Program.cs
builder.Services.AddAuthentication(NegotiateDefaults.AuthenticationScheme)
    .AddNegotiate();
builder.Services.AddAuthorization();
```

### Microsoft Entra ID (Recommended for Cloud/Hybrid)

For Azure-hosted or hybrid environments:

```csharp
builder.Services.AddAuthentication(OpenIdConnectDefaults.AuthenticationScheme)
    .AddMicrosoftIdentityWebApp(builder.Configuration.GetSection("AzureAd"));
```

### Multi-Factor Authentication (MFA)

For CJIS and sensitive data, enforce MFA through Conditional Access policies in Entra ID. This is configured at the identity provider level, not in application code.

---

## Authorization (Role-Based Access Control)

Access databases have no concept of roles. Add RBAC in your .NET app:

```csharp
// Define policies in Program.cs
builder.Services.AddAuthorizationBuilder()
    .AddPolicy("CanEditOrders", policy =>
        policy.RequireRole("CourtClerk", "Administrator"))
    .AddPolicy("CanViewReports", policy =>
        policy.RequireRole("CourtClerk", "Supervisor", "Administrator"))
    .AddPolicy("CanManageUsers", policy =>
        policy.RequireRole("Administrator"));
```

Protect pages with the `[Authorize]` attribute:

```razor
@page "/court-orders/new"
@attribute [Authorize(Policy = "CanEditOrders")]
```

Protect individual UI elements:

```razor
<AuthorizeView Policy="CanEditOrders">
    <Authorized>
        <MudButton OnClick="SaveOrder">Save</MudButton>
    </Authorized>
    <NotAuthorized>
        <MudAlert Severity="Severity.Warning">Read-only access</MudAlert>
    </NotAuthorized>
</AuthorizeView>
```

---

## Audit Logging

Access has zero audit capability. Add comprehensive logging:

```csharp
// Services/AuditService.cs
public class AuditService
{
    private readonly AppDbContext _db;
    private readonly IHttpContextAccessor _httpContext;

    public AuditService(AppDbContext db, IHttpContextAccessor httpContext)
    {
        _db = db;
        _httpContext = httpContext;
    }

    public async Task LogAsync(string action, string entity, string entityId, string? details = null)
    {
        var user = _httpContext.HttpContext?.User?.Identity?.Name ?? "Unknown";

        _db.AuditLogs.Add(new AuditLog
        {
            Timestamp = DateTime.UtcNow,
            User = user,
            Action = action,          // "Create", "Update", "Delete", "View"
            Entity = entity,          // "CourtOrder", "Resident"
            EntityId = entityId,
            Details = details,
            IpAddress = _httpContext.HttpContext?.Connection?.RemoteIpAddress?.ToString()
        });

        await _db.SaveChangesAsync();
    }
}
```

Use it in service methods:

```csharp
public async Task UpdateOrderAsync(CourtOrder order)
{
    _db.CourtOrders.Update(order);
    await _db.SaveChangesAsync();
    await _audit.LogAsync("Update", "CourtOrder", $"{order.Number}/{order.Request:d}",
        $"Updated by {_httpContext.HttpContext?.User?.Identity?.Name}");
}
```

---

## Data Protection

### Connection String Security

**Never** store connection strings with credentials in `appsettings.json` committed to source control.

**For development:**
```bash
dotnet user-secrets set "ConnectionStrings:CourtDb" "Server=...;Database=...;Trusted_Connection=True;"
```

**For production, use one of:**
- Azure Key Vault
- Environment variables
- Windows DPAPI (encrypted sections in IIS)

**Always use Windows/Integrated authentication** to SQL Server when possible — no password in the connection string:

```json
{
  "ConnectionStrings": {
    "CourtDb": "Server=SQLSERVER;Database=MyDb;Trusted_Connection=True;TrustServerCertificate=False;Encrypt=True;"
  }
}
```

### SQL Server Encryption

Enable **Transparent Data Encryption (TDE)** for data at rest:

```sql
-- On the SQL Server
ALTER DATABASE ResidentInformation SET ENCRYPTION ON;
```

Enforce **encrypted connections** (`Encrypt=True` in connection string).

### Sensitive Data Handling

Use Data Annotations to mark sensitive properties:

```csharp
public class Resident
{
    public int Number { get; set; }

    [PersonalData]
    public string? FirstName { get; set; }

    [PersonalData]
    public string? LastName { get; set; }

    [PersonalData]
    public string? SSN { get; set; }
}
```

---

## HTTPS / TLS

**Always enforce HTTPS** in production:

```csharp
// Program.cs
if (!app.Environment.IsDevelopment())
{
    app.UseHsts();
}
app.UseHttpsRedirection();
```

Configure strict transport security headers:

```csharp
builder.Services.AddHsts(options =>
{
    options.MaxAge = TimeSpan.FromDays(365);
    options.IncludeSubDomains = true;
    options.Preload = true;
});
```

---

## Security Headers

Add security headers to prevent common web attacks:

```csharp
// Program.cs — add middleware
app.Use(async (context, next) =>
{
    context.Response.Headers.Append("X-Content-Type-Options", "nosniff");
    context.Response.Headers.Append("X-Frame-Options", "DENY");
    context.Response.Headers.Append("Referrer-Policy", "strict-origin-when-cross-origin");
    context.Response.Headers.Append("Permissions-Policy", "camera=(), microphone=(), geolocation=()");
    context.Response.Headers.Append("Content-Security-Policy",
        "default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; font-src 'self' https://fonts.gstatic.com;");
    await next();
});
```

---

## Session Security

Blazor Server uses SignalR circuits. Configure timeouts for compliance:

```csharp
// Program.cs
builder.Services.AddServerSideBlazor(options =>
{
    options.DisconnectedCircuitRetentionPeriod = TimeSpan.FromMinutes(5);
    options.JSInteropDefaultCallTimeout = TimeSpan.FromSeconds(30);
});
```

For CJIS compliance, enforce session timeout with an inactivity timer:

```razor
@* Add to MainLayout.razor *@
@inject NavigationManager Navigation

@code {
    private Timer? _inactivityTimer;
    private const int TimeoutMinutes = 30; // CJIS requires ≤30 minutes

    protected override void OnInitialized()
    {
        ResetTimer();
    }

    private void ResetTimer()
    {
        _inactivityTimer?.Dispose();
        _inactivityTimer = new Timer(_ =>
        {
            InvokeAsync(() => Navigation.NavigateTo("/session-expired", true));
        }, null, TimeSpan.FromMinutes(TimeoutMinutes), Timeout.InfiniteTimeSpan);
    }
}
```

---

## Dependency Security

Keep NuGet packages updated and scanned:

```bash
# Check for known vulnerabilities
dotnet list package --vulnerable

# Keep packages updated
dotnet outdated    # (install dotnet-outdated-tool globally)
```

Add **Dependabot** to your GitHub repository (`.github/dependabot.yml`):

```yaml
version: 2
updates:
  - package-ecosystem: "nuget"
    directory: "/"
    schedule:
      interval: "weekly"
    open-pull-requests-limit: 10
```

---

## .gitignore Security

Ensure sensitive files are never committed:

```gitignore
# Secrets
*.pfx
*.key
appsettings.Production.json
appsettings.*.local.json

# User secrets
secrets.json

# Database files (never commit Access files!)
*.accdb
*.mdb
*.laccdb
*.ldb
```

---

## CJIS Security Policy Checklist

For criminal justice applications, ensure:

- [ ] **5.5.2** — Multi-factor authentication for remote access
- [ ] **5.5.6** — Session lock after 30 minutes of inactivity
- [ ] **5.4** — Audit logging of access to criminal justice information
- [ ] **5.10.1** — Data encryption in transit (TLS 1.2+)
- [ ] **5.10.1.2** — Data encryption at rest (TDE or Azure encryption)
- [ ] **5.6.2** — Role-based access control
- [ ] **5.4.1.1** — Log successful/failed login attempts
- [ ] **5.13** — Security awareness training for all personnel

---

## Quick Security Checklist for Every Migration

- [ ] Windows Authentication or Entra ID (no local user/password auth)
- [ ] Role-based authorization on all pages and API endpoints
- [ ] Audit logging on all create/update/delete operations
- [ ] HTTPS enforced with HSTS
- [ ] Connection strings use Integrated Security (no embedded passwords)
- [ ] SQL Server TDE enabled for sensitive databases
- [ ] Security headers configured (CSP, X-Frame-Options, etc.)
- [ ] Session timeout configured (≤30 min for CJIS)
- [ ] Dependabot enabled for vulnerability scanning
- [ ] `.gitignore` excludes secrets, credentials, and database files
- [ ] No PII/PHI in application logs
- [ ] Input validation on all user-provided data (EF Core parameterizes by default)
