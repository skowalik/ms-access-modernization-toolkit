# Step-by-Step Migration Guide

A complete walkthrough for converting a Microsoft Access application to a .NET Blazor web application.

## Prerequisites

Before you start, make sure you have:

- [ ] The `.accdb` (or `.mdb`) file
- [ ] Access to the SQL Server it connects to (if applicable)
- [ ] [.NET 10 SDK](https://dotnet.microsoft.com/download/dotnet/10.0)
- [ ] [Access Database Engine 64-bit](https://www.microsoft.com/en-us/download/details.aspx?id=54920)
- [ ] PowerShell 7+

## Phase 1: Discovery (1-2 hours)

### 1.1 Run the Schema Extractor

```powershell
.\scripts\Extract-AccessSchema.ps1 -Path "C:\path\to\your\app.accdb" -OutputPath "my-app-schema.md"
```

This generates a complete report of every table, query (with SQL), form, report, macro, and module in the Access database.

### 1.2 Identify the Data Source

Open the schema report and check:

- **If you see "Linked/Pass-Through Tables"** → Data is in SQL Server (easier migration)
- **If you see only "Tables"** → Data is local to Access (need to migrate data first)

### 1.3 Catalog the Application

Create a mapping document:

| Access Object | Purpose | Priority | .NET Equivalent |
|---------------|---------|----------|-----------------|
| Form: MainMenu | Navigation | High | Sidebar NavMenu |
| Form: CustomerEntry | Data entry | High | CustomerForm.razor |
| Query: ActiveCustomers | List active | High | CustomerService.GetActive() |
| Report: MonthlyReport | Print | Medium | MonthlyReport.razor |

## Phase 2: Project Setup (30 minutes)

### 2.1 Create the Blazor Project

```bash
dotnet new blazor --name MyApp --framework net10.0 --interactivity Server --output MyApp
cd MyApp
```

### 2.2 Add NuGet Packages

```bash
dotnet add package Microsoft.EntityFrameworkCore.SqlServer
dotnet add package MudBlazor
dotnet add package Microsoft.AspNetCore.Authentication.Negotiate
```

### 2.3 Configure Program.cs

```csharp
using Microsoft.EntityFrameworkCore;
using MudBlazor.Services;
using MyApp.Data;
using MyApp.Services;

var builder = WebApplication.CreateBuilder(args);

// Database
builder.Services.AddDbContext<AppDbContext>(options =>
    options.UseSqlServer(builder.Configuration.GetConnectionString("DefaultConnection")));

// Services
builder.Services.AddScoped<CustomerService>();

// MudBlazor
builder.Services.AddMudServices();

// Auth
builder.Services.AddAuthentication(NegotiateDefaults.AuthenticationScheme)
    .AddNegotiate();
builder.Services.AddAuthorization();

// Blazor
builder.Services.AddRazorComponents()
    .AddInteractiveServerComponents();

var app = builder.Build();
// ... standard middleware ...
app.Run();
```

### 2.4 Add MudBlazor to App.razor

Replace the default CSS with MudBlazor:

```html
<link href="https://fonts.googleapis.com/css?family=Roboto:300,400,500,700&display=swap" rel="stylesheet" />
<link href="_content/MudBlazor/MudBlazor.min.css" rel="stylesheet" />
<!-- Before closing </body>: -->
<script src="_content/MudBlazor/MudBlazor.min.js"></script>
```

## Phase 3: Data Layer (1-3 hours)

### 3.1 Create Entity Models

For each table in your schema report, create a C# class:

```csharp
// Models/Customer.cs
public class Customer
{
    public int Id { get; set; }
    public string? FirstName { get; set; }
    public string? LastName { get; set; }
    public string FullName => $"{FirstName} {LastName}";
}
```

### 3.2 Create the DbContext

Map your entities to the actual SQL Server table names:

```csharp
// Data/AppDbContext.cs
public class AppDbContext : DbContext
{
    public AppDbContext(DbContextOptions<AppDbContext> options) : base(options) { }

    public DbSet<Customer> Customers => Set<Customer>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<Customer>(entity =>
        {
            entity.ToTable("tblCustomers");  // Access table name
            entity.HasKey(e => e.Id);
            entity.Property(e => e.FirstName).HasColumnName("First Name");
            entity.Property(e => e.LastName).HasColumnName("Last Name");
            entity.Ignore(e => e.FullName);  // Computed, not in DB
        });
    }
}
```

### 3.3 Create Service Classes

Translate each Access query into a service method:

```csharp
// Services/CustomerService.cs
public class CustomerService
{
    private readonly AppDbContext _db;
    public CustomerService(AppDbContext db) => _db = db;

    // Translates Access query "ActiveCustomers"
    public async Task<List<Customer>> GetActiveAsync()
    {
        return await _db.Customers
            .Where(c => c.IsActive)
            .OrderBy(c => c.LastName)
            .ToListAsync();
    }
}
```

## Phase 4: UI Layer (2-5 hours)

### 4.1 Set Up the Layout

Create a `MainLayout.razor` with MudBlazor navigation matching the Access switchboard/menu:

```razor
<MudThemeProvider />
<MudPopoverProvider />
<MudDialogProvider />
<MudSnackbarProvider />

<MudLayout>
    <MudAppBar>My Application</MudAppBar>
    <MudDrawer>
        <MudNavMenu>
            <MudNavLink Href="/customers">Customers</MudNavLink>
            <MudNavLink Href="/orders">Orders</MudNavLink>
        </MudNavMenu>
    </MudDrawer>
    <MudMainContent>@Body</MudMainContent>
</MudLayout>
```

### 4.2 Create Pages for Each Form

For each Access form, create a Blazor `.razor` page:

```razor
@page "/customers"
@inject CustomerService CustomerService

<MudTable Items="@_customers" Hover="true" Striped="true">
    <HeaderContent>
        <MudTh>Name</MudTh>
        <MudTh>Email</MudTh>
    </HeaderContent>
    <RowTemplate>
        <MudTd>@context.FullName</MudTd>
        <MudTd>@context.Email</MudTd>
    </RowTemplate>
</MudTable>

@code {
    private List<Customer>? _customers;

    protected override async Task OnInitializedAsync()
    {
        _customers = await CustomerService.GetActiveAsync();
    }
}
```

## Phase 5: Security (Critical — Do Not Skip)

> ⚠️ Government applications handle PII, PHI, and criminal justice data. Security must be built in from day one, not bolted on later.

See the full [Security Guide](security.md) for detailed implementation. At minimum:

### 5.1 Authentication

```csharp
// Program.cs — Windows Auth for domain-joined environments
builder.Services.AddAuthentication(NegotiateDefaults.AuthenticationScheme)
    .AddNegotiate();
builder.Services.AddAuthorization();
```

### 5.2 Role-Based Authorization

```csharp
// Protect pages
builder.Services.AddAuthorizationBuilder()
    .AddPolicy("CanEdit", policy => policy.RequireRole("Editor", "Admin"))
    .AddPolicy("CanView", policy => policy.RequireRole("Viewer", "Editor", "Admin"));
```

```razor
@* On each page *@
@attribute [Authorize(Policy = "CanEdit")]
```

### 5.3 Audit Logging

Log every data modification with who, what, when, and from where. See [security.md](security.md) for the `AuditService` implementation.

### 5.4 Connection String Security

**Never commit credentials to source control.** Use one of:

```bash
# Development — user secrets
dotnet user-secrets set "ConnectionStrings:DefaultConnection" "Server=...;Trusted_Connection=True;"

# Production — environment variables or Azure Key Vault
```

### 5.5 HTTPS and Security Headers

```csharp
app.UseHsts();
app.UseHttpsRedirection();
```

### 5.6 Session Timeout

For CJIS compliance, enforce ≤30 minute inactivity timeout. See [security.md](security.md) for implementation.

### 5.7 Dependency Scanning

Add `.github/dependabot.yml` to your repository:

```yaml
version: 2
updates:
  - package-ecosystem: "nuget"
    directory: "/"
    schedule:
      interval: "weekly"
```

## Phase 6: Testing (1-2 hours)

### 6.1 Create a Test Project

```bash
dotnet new xunit --name MyApp.Tests --framework net10.0
cd MyApp.Tests
dotnet add reference ../MyApp/MyApp.csproj
dotnet add package Microsoft.EntityFrameworkCore.InMemory
```

### 6.2 Write Service Tests

```csharp
[Fact]
public async Task GetActive_ReturnsOnlyActiveCustomers()
{
    var context = CreateInMemoryContext(); // seed with test data
    var service = new CustomerService(context);

    var results = await service.GetActiveAsync();

    Assert.All(results, c => Assert.True(c.IsActive));
}
```

## Phase 7: Deploy

### Option A: IIS (on-premises)
```bash
dotnet publish -c Release -o ./publish
# Deploy to IIS with Windows Auth enabled
```

### Option B: Azure App Service
```bash
az webapp create --name myapp --resource-group myrg --plan myplan
dotnet publish -c Release
az webapp deploy --name myapp --src-path ./publish
```

## Real-World Example

See the [FL DCF Court Order Tracker](https://github.com/skowalik/fl-dcf-court-access) — a complete modernization of a court order tracking Access application used by the Florida Department of Children and Families.
