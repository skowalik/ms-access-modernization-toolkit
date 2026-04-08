# Copilot Instructions for Access-to-.NET Modernization
# Copy this file to .github/copilot-instructions.md in your project repository.

## Project Context

This is a .NET 10 Blazor Server application modernized from a legacy Microsoft Access database front-end. The Access application was a UI layer connecting to an existing SQL Server database via ODBC linked tables and pass-through queries.

## Architecture

- **Frontend**: Blazor Server with MudBlazor component library
- **Data Access**: Entity Framework Core 10 mapping to existing SQL Server tables
- **Authentication**: Windows Authentication (Negotiate/Kerberos)
- **Database**: Existing SQL Server — we do NOT create or migrate the database schema

## Coding Standards

- Use async/await for all database operations
- Use LINQ query syntax (from/join/where/select) for complex queries to match the original Access SQL structure
- Use method syntax (.Where/.OrderBy/.Select) for simple queries
- Return view models from service methods, not raw entities
- Keep Blazor components thin — business logic belongs in service classes
- Use `DateTime?` (nullable) for all date columns — Access dates are frequently null
- Use computed properties on models for formatted names and calculated dates

## Security Requirements (CRITICAL)

This application handles sensitive government data. Every piece of code must follow these rules:

1. **Authorization**: Every page MUST have an `[Authorize]` attribute. Use policy-based authorization.
2. **Audit logging**: Every create, update, and delete operation MUST be logged with user identity and timestamp.
3. **No secrets in code**: Connection strings use Integrated Security only. No passwords in source code or config files committed to git.
4. **Input validation**: All user input must be validated. EF Core parameterizes queries by default — never use raw string concatenation in SQL.
5. **HTTPS only**: All responses must include security headers (CSP, X-Frame-Options, HSTS).
6. **Session timeout**: Enforce ≤30 minute inactivity timeout for CJIS compliance.
7. **No PII in logs**: Never log names, SSNs, case numbers, or other PII. Log entity IDs only.

## Entity Framework Conventions

- Map to existing SQL Server table names (which may differ from C# class names)
- Use `HasColumnName()` for columns with spaces or special characters
- Use `HasNoKey()` for SQL Server views
- Use `Ignore()` for computed C# properties that don't exist in the database
- Use composite keys where Access uses Number + Date as the key

## Blazor / MudBlazor Conventions

- Use `<MudTable>` for data grids (equivalent to Access datasheet view)
- Use `<MudDatePicker>` with `DateFormat="MM/dd/yyyy"` and `Editable="true"` for date fields
- Use `<MudAutocomplete>` for resident/record pickers (equivalent to Access combo boxes)
- Use `<MudChip>` with color coding for status indicators (renewals due, overdue, etc.)
- Use `ISnackbar` for success/error messages (equivalent to Access MsgBox)
- Format all dates as MM/dd/yyyy for US government users
- Include search/filter on all data grid pages

## Access SQL to LINQ Translation

When translating Access queries:
- `DISTINCTROW` → usually just remove it, or use `.Distinct()`
- `Now()` → `DateTime.Now`
- `Date()` → `DateTime.Today`
- `DateAdd("d", N, [Field])` → `field.Value.AddDays(N)`
- `[Field] Is Null` → `field == null`
- `[Field1] & ", " & [Field2]` → `$"{field1}, {field2}"`
- `True/False` → `bool` (C# handles the mapping)
- `Nz([Field], default)` → `field ?? default`
- Column names in brackets `[First Name]` → map with `HasColumnName("First Name")`

## Testing

- Use xUnit v3 with EF Core InMemory provider
- Create a `TestDbHelper` class that seeds realistic test data
- Test all service methods — both happy path and edge cases (nulls, empty results)
- Note: `ExecuteUpdateAsync` and `ExecuteDeleteAsync` are not supported by InMemory — test those patterns with direct entity manipulation

## File Organization

```
Models/          — Entity classes and view models
Data/            — DbContext
Services/        — Business logic (one service per domain area)
Components/
  Layout/        — MainLayout, NavMenu
  Pages/
    [Feature]/   — Blazor pages grouped by feature area
  Shared/        — Reusable child components
```
