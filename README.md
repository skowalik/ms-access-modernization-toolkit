# Microsoft Access Modernization Toolkit

**A practical guide and toolkit for modernizing legacy Microsoft Access applications to .NET web applications — powered by GitHub Copilot.**

Built for State, Local, Education, and Department (SLED) government teams — and anyone maintaining Access databases — who need to migrate to modern, supportable, cloud-ready applications.

> **The workflow:** Extract your Access schema → Feed it to GitHub Copilot as context → Copilot generates the .NET application → You review, test, and deploy.

---

## 🚀 How It Works (The Copilot-Powered Workflow)

```
 ┌─────────────┐    ┌────────────────┐    ┌─────────────────┐    ┌──────────────┐
 │  1. EXTRACT  │    │ 2. ADD COPILOT │    │ 3. COPILOT      │    │ 4. REVIEW    │
 │  schema from │───►│ instructions   │───►│ generates the   │───►│ + secure     │
 │  Access DB   │    │ to your repo   │    │ .NET app        │    │ + test       │
 │              │    │                │    │                 │    │ + deploy     │
 │  PowerShell  │    │ .github/       │    │ Models,Services │    │              │
 │  script      │    │ copilot-       │    │ DbContext,Pages │    │ You are the  │
 │  (automated) │    │ instructions   │    │ Tests,Security  │    │ architect    │
 └─────────────┘    └────────────────┘    └─────────────────┘    └──────────────┘
```

1. **Extract** — Run our PowerShell script to pull every table, query, form, and report from your `.accdb` file into a structured Markdown report
2. **Configure** — Drop our Copilot instructions file into your repo so Copilot understands the security requirements, coding standards, and Access-to-.NET translation patterns
3. **Generate** — Tell Copilot to read the schema report and build the application. It generates entity models, EF Core mappings, service classes, Blazor pages, and unit tests
4. **Review** — You review the output, verify security controls, test against real data, and deploy

📖 **Full Copilot workflow guide: [docs/copilot-workflow.md](docs/copilot-workflow.md)**

---

## 🤔 What Is Microsoft Access (and Why Does It Matter)?

If you've joined a government IT team recently, you may have inherited applications built with **Microsoft Access** — a desktop database tool from Microsoft that's been around since 1992. Here's what you need to know:

### Access in 30 Seconds

Microsoft Access is a **desktop database application** bundled with Microsoft Office. It combines:

- **A relational database engine** (Jet/ACE) that stores data in `.mdb` or `.accdb` files
- **A visual form designer** for building data-entry screens (no HTML/CSS — drag-and-drop)
- **A report designer** for printable output
- **A query builder** (SQL-like, but with a visual interface)
- **VBA (Visual Basic for Applications)** for business logic and automation

Think of it as a low-code app builder from the 1990s. Non-developers could build functional line-of-business apps — and millions of them did.

### Why Government Agencies Still Use Access

Access was incredibly popular in government because:

1. **No IT department needed** — department staff could build their own tools
2. **Bundled with Office** — no extra licensing costs
3. **Quick prototyping** — a working app in hours, not months
4. **File-based** — just copy the `.accdb` file to share

The result? Thousands of "shadow IT" applications running critical government workflows — tracking cases, managing court orders, scheduling inspections, reporting compliance data.

### Why We Need to Modernize

These Access apps served their purpose, but they have serious limitations:

| Problem | Impact |
|---------|--------|
| **Single-user or limited multi-user** | File locking, corruption with concurrent users |
| **Desktop-only** | Can't be used remotely or on mobile devices |
| **No audit trail** | Critical for compliance (CJIS, HIPAA, FERPA) |
| **Security gaps** | No role-based access, no encryption at rest, no MFA |
| **Fragile architecture** | One corrupt file = entire app down |
| **Knowledge drain** | VBA/Access skills are increasingly rare |
| **No CI/CD** | Can't version control, test, or deploy automatically |
| **End of evolution** | Microsoft is not investing in Access platform improvements |

---

## 🏗️ Architecture: Access vs. Modern Web App

Understanding the Access architecture helps you plan the migration:

```
┌─────────────────────────────────────────────────────────────────┐
│                    LEGACY ACCESS APPLICATION                     │
│                                                                 │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐       │
│  │  Forms   │  │ Reports  │  │ Queries  │  │  VBA     │       │
│  │(UI Layer)│  │(Print)   │  │(Data)    │  │(Logic)   │       │
│  └────┬─────┘  └────┬─────┘  └────┬─────┘  └────┬─────┘       │
│       └──────────────┴──────────────┴──────────────┘            │
│                          │                                      │
│              ┌───────────┴───────────┐                          │
│              │    ACE Database       │  ◄── .accdb file         │
│              │    Engine (Jet)       │      (or linked to       │
│              └───────────┬───────────┘       SQL Server)        │
│                          │                                      │
│              ┌───────────┴───────────┐                          │
│              │   Pass-Through or     │  ◄── Many Access apps    │
│              │   Linked Tables       │      use SQL Server      │
│              │   to SQL Server       │      as the real DB      │
│              └───────────────────────┘                          │
└─────────────────────────────────────────────────────────────────┘
                          │
                    MODERNIZES TO
                          │
                          ▼
┌─────────────────────────────────────────────────────────────────┐
│                  .NET BLAZOR WEB APPLICATION                     │
│                                                                 │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐       │
│  │  Blazor  │  │  Report  │  │ EF Core  │  │ Service  │       │
│  │Components│  │  Pages   │  │ Queries  │  │  Layer   │       │
│  │(UI Layer)│  │(Print)   │  │(Data)    │  │(Logic)   │       │
│  └────┬─────┘  └────┬─────┘  └────┬─────┘  └────┬─────┘       │
│       └──────────────┴──────────────┴──────────────┘            │
│                          │                                      │
│              ┌───────────┴───────────┐                          │
│              │  Entity Framework     │  ◄── Maps to same        │
│              │  Core (ORM)           │      SQL Server DB       │
│              └───────────┬───────────┘                          │
│                          │                                      │
│              ┌───────────┴───────────┐                          │
│              │     SQL Server        │  ◄── Same database,      │
│              │     (existing)        │      no data migration!  │
│              └───────────────────────┘                          │
└─────────────────────────────────────────────────────────────────┘
```

**Key insight:** Many Access apps are just a UI layer on top of SQL Server. The database stays the same — you're only replacing the front-end.

---

## 📋 Migration Process Overview

### Step 1: Discover What You Have

Before writing any code, you need to understand the Access application:

```
┌──────────────┐    ┌──────────────┐    ┌──────────────┐
│  Extract      │    │  Document    │    │  Map to      │
│  Schema       │───►│  Business    │───►│  Modern      │
│  & Queries    │    │  Logic       │    │  Equivalents │
│              │    │              │    │              │
│  • Tables    │    │  • Forms     │    │  • Blazor    │
│  • Columns   │    │  • Reports   │    │    Pages     │
│  • Queries   │    │  • VBA Code  │    │  • Services  │
│  • Relations │    │  • Macros    │    │  • EF Core   │
└──────────────┘    └──────────────┘    └──────────────┘
```

We provide a **PowerShell extraction script** ([scripts/Extract-AccessSchema.ps1](scripts/Extract-AccessSchema.ps1)) that automatically pulls all of this from an `.accdb` file.

### Step 2: Create the .NET Project

Use our Blazor Server template as a starting point — it includes:
- MudBlazor UI components (modern Material Design)
- Entity Framework Core configured for SQL Server
- Windows Authentication (for domain-joined environments)
- Project structure matching Access concepts

### Step 3: Map Access Objects to .NET

| Access Object | .NET Equivalent | Notes |
|---------------|-----------------|-------|
| **Table** | EF Core Entity (C# class) | Map to existing SQL Server tables |
| **Query (Select)** | LINQ query in a Service class | Translates cleanly to LINQ |
| **Query (Action)** | Service method with `SaveChanges` | INSERT/UPDATE/DELETE |
| **Form** | Blazor `.razor` component | MudBlazor provides data grids, forms |
| **Subform** | Child Blazor component | Embedded in parent component |
| **Report** | Blazor page with print CSS | Or export to PDF/Excel |
| **Macro** | Service method or button handler | `OnClick` event handlers |
| **VBA Module** | C# Service class | Business logic lives in services |
| **Linked Table** | EF Core `DbSet<T>` | Same SQL Server connection |
| **Pass-Through Query** | Raw SQL or stored procedure | `FromSqlRaw()` in EF Core |
| **Parameter Query** | Method parameter → LINQ `.Where()` | Type-safe filtering |
| **Combo Box (Lookup)** | `<MudAutocomplete>` or `<MudSelect>` | Bound to service data |

### Step 4: Translate Queries

Access SQL is similar to standard SQL but has quirks. Here's how common patterns translate:

**Access:**
```sql
SELECT DISTINCTROW [Last Name] & ", " & [First Name] AS Resident,
       [Order]+89 AS Renewal
FROM Court INNER JOIN RtBio ON Court.Number = RtBio.Number
WHERE Court.Active = True AND RtEpisode.DOD Is Null
ORDER BY [Last Name];
```

**C# LINQ (EF Core):**
```csharp
var results = from c in _db.CourtOrders
              join bio in _db.Residents on c.Number equals bio.Number
              where c.Active && ep.DOD == null
              orderby bio.LastName
              select new
              {
                  Resident = $"{bio.LastName}, {bio.FirstName}",
                  Renewal = c.Order.HasValue ? c.Order.Value.AddDays(89) : (DateTime?)null
              };
```

### Step 5: Build the UI

Access forms map to Blazor components. Here's the conceptual translation:

| Access Form Feature | Blazor + MudBlazor |
|--------------------|--------------------|
| Text Box | `<MudTextField>` |
| Combo Box | `<MudSelect>` or `<MudAutocomplete>` |
| Check Box | `<MudCheckBox>` |
| Date Picker | `<MudDatePicker>` |
| List Box | `<MudList>` |
| Datasheet View | `<MudTable>` with sorting/paging |
| Tab Control | `<MudTabs>` |
| Command Button | `<MudButton>` |
| Subform | Child `.razor` component |
| Navigation Buttons | Sidebar `<MudNavMenu>` |
| MsgBox | `ISnackbar.Add()` or `<MudDialog>` |

### Step 6: Secure the Application

Government apps handle sensitive data. Security is not optional:

- **Authentication** — Windows Auth (on-prem) or Microsoft Entra ID (cloud)
- **Authorization** — Role-based access control on every page
- **Audit logging** — Log all data access with user identity and timestamp
- **Encryption** — TLS in transit, TDE at rest, no plaintext connection strings
- **Session management** — Inactivity timeout (≤30 min for CJIS)
- **Dependency scanning** — Dependabot for NuGet vulnerability alerts

📖 See [docs/security.md](docs/security.md) for the complete security guide with CJIS, HIPAA, and FERPA checklists.

### Step 7: Test and Deploy

- Write unit tests for service methods (xUnit + EF Core InMemory)
- Deploy to IIS, Azure App Service, or container
- Configure Windows Authentication in production

---

## 🚀 Quick Start

### Prerequisites

- [.NET 10 SDK](https://dotnet.microsoft.com/download/dotnet/10.0) (or latest LTS)
- SQL Server (local or remote)
- The `.accdb` file you want to modernize
- PowerShell 7+ (for the extraction script)
- Access Database Engine (64-bit) — [download](https://www.microsoft.com/en-us/download/details.aspx?id=54920)

### 1. Extract Your Access Schema

```powershell
# Clone this toolkit
git clone https://github.com/skowalik/ms-access-modernization-toolkit.git
cd ms-access-modernization-toolkit

# Run the extraction script
.\scripts\Extract-AccessSchema.ps1 -Path "C:\path\to\your\database.accdb"
```

This produces a `schema-report.md` with all tables, columns, queries, forms, reports, and VBA modules.

### 2. Set Up Your New Project with Copilot Instructions

```bash
# Create a new Blazor Server app
dotnet new blazor --name MyApp --framework net10.0 --interactivity Server

# Add required packages
cd MyApp
dotnet add package Microsoft.EntityFrameworkCore.SqlServer
dotnet add package MudBlazor
dotnet add package Microsoft.AspNetCore.Authentication.Negotiate

# Add the Copilot instructions file — this is the key step
mkdir .github
cp ../ms-access-modernization-toolkit/templates/copilot-instructions.md .github/copilot-instructions.md

# Copy the schema report so Copilot can read it
cp ../ms-access-modernization-toolkit/schema-report.md ./schema-report.md
```

### 3. Let Copilot Build the Application

Open GitHub Copilot (CLI, VS Code Chat, or Visual Studio Chat) and prompt:

```
I have a Microsoft Access database that I need to modernize to a .NET 10
Blazor Server app. The Access schema report is in schema-report.md.
Please read it and generate the full application: entity models, DbContext,
service classes, Blazor pages with MudBlazor, unit tests, and security
configuration including audit logging and authorization.
```

Copilot reads the schema report, understands the table structures and query SQL, and generates the complete application.

### 4. Review, Secure, and Deploy

📖 See [docs/copilot-workflow.md](docs/copilot-workflow.md) for the detailed Copilot workflow.
📖 See [docs/security.md](docs/security.md) for the CJIS/HIPAA security checklist.

---

## 📁 Repository Structure

```
ms-access-modernization-toolkit/
├── README.md                    # This file
├── docs/
│   ├── copilot-workflow.md      # ⭐ How to use Copilot for the migration
│   ├── what-is-access.md        # Deep dive for newcomers
│   ├── step-by-step-guide.md    # Full migration walkthrough
│   ├── security.md              # CJIS/HIPAA/FERPA security guide
│   ├── query-translation.md     # Access SQL → LINQ cheat sheet
│   ├── form-translation.md      # Access Forms → Blazor components
│   └── common-pitfalls.md       # Gotchas and how to handle them
├── scripts/
│   └── Extract-AccessSchema.ps1 # Schema extraction tool
├── templates/
│   └── copilot-instructions.md  # ⭐ Drop into .github/ in your project
└── examples/
    └── court-order-tracker/     # Real-world example (FL DCF)
```

---

## 🎓 Additional Resources

- [Entity Framework Core Documentation](https://learn.microsoft.com/en-us/ef/core/)
- [Blazor Documentation](https://learn.microsoft.com/en-us/aspnet/core/blazor/)
- [MudBlazor Components](https://mudblazor.com/)
- [Access SQL vs. T-SQL Reference](https://learn.microsoft.com/en-us/office/client-developer/access/desktop-database-reference/comparison-of-microsoft-access-sql-and-ansi-sql)

---

## 📝 License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.

---

## 🤝 Contributing

Contributions welcome! If you've modernized an Access app and want to share patterns, please open a PR.

---

*Built by Microsoft's SLED team to help government agencies modernize legacy applications.*
