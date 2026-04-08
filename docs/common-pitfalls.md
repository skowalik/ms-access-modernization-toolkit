# Common Pitfalls When Modernizing Access Applications

Lessons learned from real-world Access-to-.NET migrations.

## 1. The Database Isn't Where You Think

**Pitfall:** You open the `.accdb` file and see tables, but there's no data — or the data is stale.

**What's happening:** The Access file uses **linked tables** pointing to SQL Server (or another `.accdb` on a file share). The tables you see are shortcuts, not actual data.

**How to check:**
```powershell
# Run the extraction script — it reports linked/pass-through tables
.\scripts\Extract-AccessSchema.ps1 -Path "C:\path\to\database.accdb"
```

**Impact:** If data is in SQL Server, your migration is easier — you only replace the front-end. If it's in a local `.accdb`, you need to migrate the data first.

## 2. Column Names with Spaces and Special Characters

**Pitfall:** Access happily allows `[First Name]`, `[CaseNo:]`, `[LOA Date]` as column names. SQL Server allows them too, but they're painful in C#.

**Solution:** Map clean C# property names to messy column names:

```csharp
entity.Property(e => e.FirstName).HasColumnName("First Name");
entity.Property(e => e.CaseNo).HasColumnName("CaseNo:");
```

## 3. DISTINCTROW Doesn't Exist in T-SQL

**Pitfall:** Access SQL uses `DISTINCTROW` (not `DISTINCT`). It's not a standard SQL keyword and doesn't translate directly.

**What it means:** `DISTINCTROW` removes duplicate rows based on the underlying table(s), not the selected columns. In most cases, you can ignore it or use `DISTINCT`.

## 4. Yes/No Fields Are Not What You Expect

**Pitfall:** Access `Yes/No` fields store `-1` for True and `0` for False (not `1` and `0`).

**In EF Core:** Map to `bool` — EF Core handles the conversion automatically when talking to SQL Server.

## 5. The Composite Key Problem

**Pitfall:** Many Access tables don't have proper primary keys, or they use composite keys that aren't obvious.

**Solution:** Examine the data carefully. Look for natural keys (e.g., `Number` + `Request` date). Configure in EF Core:

```csharp
entity.HasKey(e => new { e.Number, e.Request });
```

## 6. Pass-Through Queries Are Raw SQL

**Pitfall:** Pass-through queries send SQL directly to SQL Server, bypassing the Access query engine. The SQL syntax may differ from what you see in other Access queries.

**Solution:** These queries often reference SQL Server views or stored procedures. Map them directly in EF Core:

```csharp
// For views
modelBuilder.Entity<CurrentResident>().ToView("qryCurrentResidents").HasNoKey();
```

## 7. Forms Have Hidden Business Logic

**Pitfall:** Business logic isn't just in VBA modules — it's scattered across form events (`On Load`, `Before Update`, `On Click`), default values, validation rules, and calculated controls.

**Where to look:**
- Form Record Source (the query that feeds the form)
- Control Source expressions (calculated fields on the form)
- Before Update events (validation)
- On Click events (navigation, actions)
- Default Value properties (auto-fill logic)

## 8. Renewal/Date Calculations Vary

**Pitfall:** Different queries in the same Access app may calculate dates differently. We found `[Order]+89` in some queries and `[Order]+90` in others.

**Solution:** Centralize the calculation in one place in C#:

```csharp
public DateTime? Renewal => Order?.AddDays(89); // single source of truth
```

## 9. Null Handling Differences

**Pitfall:** Access is more forgiving with nulls than C#. Access will show blank for null dates; C# will throw `NullReferenceException`.

**Solution:** Always use nullable types (`DateTime?`, `string?`) for columns that can be null, and use null-conditional operators:

```csharp
// Safe
var display = order.Request?.ToString("MM/dd/yyyy") ?? "";

// Dangerous
var display = order.Request.ToString("MM/dd/yyyy"); // 💥 if null
```

## 10. Multi-User Concurrency

**Pitfall:** Access handles concurrency with file-level locking. Web apps handle it with database-level concurrency.

**Solution:** EF Core's optimistic concurrency works out of the box. For critical operations, use transactions:

```csharp
using var transaction = await _db.Database.BeginTransactionAsync();
try
{
    // ... operations ...
    await _db.SaveChangesAsync();
    await transaction.CommitAsync();
}
catch
{
    await transaction.RollbackAsync();
    throw;
}
```

## 11. ExecuteUpdate Doesn't Work in InMemory Tests

**Pitfall:** If you use `ExecuteUpdateAsync` or `ExecuteDeleteAsync` (bulk operations), the EF Core InMemory provider doesn't support them.

**Solution:** Either use SQLite for testing or write tests that use traditional entity updates for those specific operations.

## 12. Don't Forget the Print Queue Pattern

**Pitfall:** Many Access apps have a "flag for printing" pattern — users check a box, print a batch, then clear the flags. This is a UI workflow, not just a query.

**Solution:** Implement the full workflow:
1. Toggle print flag (checkbox in data grid)
2. Print queue page (shows flagged items)
3. Clear flags action (batch update after printing)
