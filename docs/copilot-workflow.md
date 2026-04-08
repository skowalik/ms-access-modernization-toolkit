# Using GitHub Copilot for Access Modernization

> This is the core workflow. GitHub Copilot does the heavy lifting — translating your Access database into a working .NET application. You provide the context; Copilot writes the code.

## Overview

The modernization workflow is designed around a simple loop:

```
┌──────────────────┐     ┌──────────────────┐     ┌──────────────────┐
│  1. EXTRACT      │     │  2. FEED TO      │     │  3. COPILOT      │
│  schema from     │────►│  Copilot as      │────►│  generates       │
│  Access DB       │     │  context         │     │  .NET code       │
└──────────────────┘     └──────────────────┘     └──────────────────┘
                                                          │
                         ┌──────────────────┐             │
                         │  4. REVIEW,      │◄────────────┘
                         │  test, iterate   │
                         └──────────────────┘
```

**You are the architect. Copilot is the developer.** You decide what gets built; Copilot writes the implementation.

---

## Prerequisites

- [GitHub Copilot](https://github.com/features/copilot) license (Individual, Business, or Enterprise)
- One of:
  - **GitHub Copilot CLI** (`gh copilot`) — terminal-based, best for full project generation
  - **GitHub Copilot Chat in VS Code** — IDE-based, great for file-by-file work
  - **GitHub Copilot Chat in Visual Studio** — same, for VS users
- The schema report from `Extract-AccessSchema.ps1`

---

## Step 1: Extract and Prepare Context

Run the extraction script to produce the schema report:

```powershell
.\scripts\Extract-AccessSchema.ps1 -Path "C:\path\to\your\database.accdb"
```

This creates `schema-report.md` — a complete inventory of every table, query (with full SQL), form, report, macro, and module in the Access database. **This file is the context that makes Copilot effective.**

---

## Step 2: Set Up Your Repository

Create your new .NET project repository and add the Copilot instructions file:

```bash
mkdir my-modernized-app
cd my-modernized-app
git init

# Copy the copilot instructions into your repo
mkdir .github
cp path/to/ms-access-modernization-toolkit/templates/copilot-instructions.md .github/copilot-instructions.md
```

The `copilot-instructions.md` file tells Copilot **how** to approach every task in your repo — it automatically applies to every Copilot interaction. See [templates/copilot-instructions.md](../templates/copilot-instructions.md).

Also copy the schema report into your repo root so Copilot can reference it:

```bash
cp path/to/schema-report.md ./schema-report.md
```

---

## Step 3: Use Copilot to Generate the Application

### Option A: Copilot CLI (Recommended for Full Project Generation)

The Copilot CLI agent can read your schema report and generate the entire project. Start it and give it the full context:

```
I have a Microsoft Access database that I need to modernize to a .NET 10 Blazor Server app.

The Access schema report is in schema-report.md in the current directory. 
Please read it and then:

1. Create a .NET 10 Blazor Server project with MudBlazor UI
2. Create EF Core entity models mapping to the existing SQL Server tables
3. Create a DbContext with proper column name mappings
4. Create service classes that replicate each Access query as a LINQ method
5. Create Blazor pages for each Access form
6. Create report pages for each Access report
7. Configure Windows Authentication
8. Add security headers and audit logging
9. Add unit tests
10. Set up the connection string for SQL Server
```

Copilot will read the schema report, understand the table structures, query SQL, form names, and generate the complete application.

### Option B: Copilot Chat in VS Code (File-by-File)

After creating the project scaffold manually, use Copilot Chat for each component:

**Generate entity models:**
```
@workspace Based on the tables in schema-report.md, create C# entity models 
in the Models/ folder. Map column names with spaces using HasColumnName. 
Include computed properties for common name concatenations.
```

**Generate DbContext:**
```
@workspace Create a DbContext in Data/AppDbContext.cs that maps the entity 
models to the SQL Server tables described in schema-report.md. Use the exact 
table and column names from the Access database.
```

**Generate services from Access queries:**
```
@workspace Look at the query SQL in schema-report.md. For each SELECT query, 
create a corresponding async method in the appropriate service class that 
uses EF Core LINQ. Translate Access SQL functions (Now(), DateAdd, & concatenation) 
to their C# equivalents.
```

**Generate Blazor pages from Access forms:**
```
@workspace The Access database has these forms: [list from schema-report.md].
Create a Blazor page for each one using MudBlazor components. Use MudTable 
for datasheet-style forms, MudTextField/MudDatePicker for data entry forms.
```

### Option C: Copilot in GitHub.com (Pull Request Review)

After generating code, use Copilot to review security:

```
Review this PR for security issues. This is a SLED government application 
that handles sensitive data. Check for: missing authorization attributes, 
connection string exposure, missing audit logging, and CJIS compliance gaps.
```

---

## Step 4: Copilot-Assisted Query Translation

The hardest part of migration is translating Access queries to LINQ. Here's how to use Copilot effectively:

### Give Copilot the Full Query Context

**Bad prompt (too vague):**
```
Convert this Access query to LINQ
```

**Good prompt (full context):**
```
Convert this Access SQL query to an EF Core LINQ method in C#.

The tables map to these C# entities:
- Court table → CourtOrder entity (Number, Request, ETO, Filed, Hearing, Order, CaseNo, Medications, Active, Print)
- RtBio table → Resident entity (Number, FirstName, LastName)  
- RtEpisode table → Episode entity (AutoNumber, Number, DOA, DOD, County, Building, TherapistFirst, TherapistLast, PsychiatristFirst, PsychiatristLast)

Access SQL:
SELECT DISTINCTROW RtBio.Number, [first Name] & " " & [last name] AS Resident,
       RtEpisode.[Psychiatrist Last], Court.Request, Court.ETO, Court.Filed,
       Court.Hearing, Court.Order, Court.[CaseNo:], [order]+89 AS Renewal
FROM (Court LEFT JOIN RtBio ON Court.Number = RtBio.Number) 
     LEFT JOIN RtEpisode ON Court.Number = RtEpisode.Number
WHERE RtEpisode.DOD Is Null Or RtEpisode.DOD > DateAdd("d",-2,Now())
ORDER BY RtBio.Number;

Return the result as an async method in a service class using a view model.
```

### Batch Translate All Queries

For maximum efficiency, paste all queries at once:

```
Here are all 20 Access queries from my application. Convert each one to 
a C# async method using EF Core LINQ. Group related queries into service 
classes (e.g., CourtOrderService, ResidentService). Use the entity models 
already defined in the Models/ folder.

[paste all query SQL from schema-report.md]
```

---

## Step 5: Copilot-Assisted Security Review

After generating the application, use Copilot to audit security:

```
Review the entire codebase for security issues. This is a SLED government 
application subject to CJIS Security Policy. Check for:

1. Pages missing [Authorize] attributes
2. Service methods that modify data without audit logging
3. Connection strings with embedded credentials
4. Missing HTTPS enforcement
5. Missing security headers (CSP, X-Frame-Options, etc.)
6. Session timeout configuration for CJIS compliance (≤30 min)
7. Sensitive data (PII/PHI) in log output
8. Missing input validation
```

---

## Step 6: Copilot-Assisted Testing

Generate comprehensive tests:

```
Create xUnit tests for all methods in CourtOrderService.cs. 
Use EF Core InMemory provider for the database context. 
Create a TestDbHelper that seeds realistic test data matching 
the production schema. Test both happy paths and edge cases 
(null dates, missing residents, empty result sets).
```

---

## Tips for Effective Copilot Prompts

### DO ✅

- **Provide the schema report** as context — Copilot can't read your Access file
- **Specify the tech stack** — ".NET 10, Blazor Server, EF Core, MudBlazor"
- **Include entity mappings** when asking about queries — Copilot needs to know the C# property names
- **Ask for security** explicitly — "add [Authorize] attributes and audit logging"
- **Request tests** alongside implementation — "generate the service method AND a unit test"
- **Reference existing files** — "@workspace look at Models/CourtOrder.cs" in VS Code

### DON'T ❌

- Don't ask Copilot to read the `.accdb` file directly — it can't parse binary files
- Don't skip the extraction step — without schema context, Copilot guesses
- Don't accept generated code without review — always check query logic and security
- Don't forget to test against real data — InMemory provider has limitations

---

## The Copilot Instructions File

The most important file in your repo is `.github/copilot-instructions.md`. It automatically applies to every Copilot interaction and ensures consistent, secure output. 

See [templates/copilot-instructions.md](../templates/copilot-instructions.md) for a ready-to-use template.
