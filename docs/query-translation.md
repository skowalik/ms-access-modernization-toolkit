# Access SQL → C# LINQ Translation Cheat Sheet

Quick reference for translating Microsoft Access queries to Entity Framework Core LINQ.

## Data Types

| Access Type | C# Type | Notes |
|-------------|---------|-------|
| AutoNumber | `int` (Identity) | EF Core: `ValueGeneratedOnAdd()` |
| Number (Long Integer) | `int` | |
| Number (Double) | `double` | |
| Currency | `decimal` | |
| Text (Short Text) | `string` | Max 255 chars in Access |
| Memo (Long Text) | `string` | |
| Date/Time | `DateTime?` | Usually nullable |
| Yes/No | `bool` | Access uses `True`/`False` |
| OLE Object | `byte[]` | Rarely used |

## Common Query Patterns

### Simple SELECT

**Access:**
```sql
SELECT * FROM Customers WHERE Active = True ORDER BY LastName;
```

**LINQ:**
```csharp
var result = await _db.Customers
    .Where(c => c.Active)
    .OrderBy(c => c.LastName)
    .ToListAsync();
```

### INNER JOIN

**Access:**
```sql
SELECT Orders.*, Customers.Name
FROM Orders INNER JOIN Customers ON Orders.CustomerID = Customers.ID
WHERE Orders.Status = "Open";
```

**LINQ:**
```csharp
var result = from o in _db.Orders
             join c in _db.Customers on o.CustomerID equals c.ID
             where o.Status == "Open"
             select new { Order = o, CustomerName = c.Name };
```

### LEFT JOIN

**Access:**
```sql
SELECT Customers.Name, Orders.OrderDate
FROM Customers LEFT JOIN Orders ON Customers.ID = Orders.CustomerID;
```

**LINQ:**
```csharp
var result = from c in _db.Customers
             join o in _db.Orders on c.ID equals o.CustomerID into orderJoin
             from o in orderJoin.DefaultIfEmpty()
             select new { c.Name, o?.OrderDate };
```

### String Concatenation

**Access:** `[Last Name] & ", " & [First Name]`

**C#:** `$"{LastName}, {FirstName}"`

### Date Functions

| Access | C# / LINQ |
|--------|-----------|
| `Now()` | `DateTime.Now` |
| `Date()` | `DateTime.Today` |
| `DateAdd("d", 90, [OrderDate])` | `order.OrderDate.Value.AddDays(90)` |
| `DateDiff("d", [Start], [End])` | `(end - start).Days` |
| `Year([Date])` | `date.Year` |
| `Month([Date])` | `date.Month` |

### NULL Handling

**Access:** `WHERE [Field] Is Null`

**LINQ:** `.Where(x => x.Field == null)`

**Access:** `WHERE [Field] Is Not Null`

**LINQ:** `.Where(x => x.Field != null)`

**Access:** `Nz([Field], "default")`

**C#:** `field ?? "default"`

### Aggregate Functions

**Access:**
```sql
SELECT CustomerID, Count(*) AS OrderCount, Sum(Total) AS TotalAmount
FROM Orders
GROUP BY CustomerID
HAVING Count(*) > 5;
```

**LINQ:**
```csharp
var result = _db.Orders
    .GroupBy(o => o.CustomerID)
    .Where(g => g.Count() > 5)
    .Select(g => new
    {
        CustomerID = g.Key,
        OrderCount = g.Count(),
        TotalAmount = g.Sum(o => o.Total)
    });
```

### Parameter Queries

**Access:**
```sql
PARAMETERS [Enter Start Date] DateTime, [Enter End Date] DateTime;
SELECT * FROM Orders
WHERE OrderDate >= [Enter Start Date] AND OrderDate <= [Enter End Date];
```

**C# Service Method:**
```csharp
public async Task<List<Order>> GetOrdersByDateRange(DateTime startDate, DateTime endDate)
{
    return await _db.Orders
        .Where(o => o.OrderDate >= startDate && o.OrderDate <= endDate)
        .ToListAsync();
}
```

### UPDATE (Action Query)

**Access:**
```sql
UPDATE Orders SET Status = "Closed" WHERE OrderDate < Date()-30;
```

**EF Core:**
```csharp
await _db.Orders
    .Where(o => o.OrderDate < DateTime.Today.AddDays(-30))
    .ExecuteUpdateAsync(s => s.SetProperty(o => o.Status, "Closed"));
```

### DISTINCTROW

`DISTINCTROW` is Access-specific. In most cases, you can just use `DISTINCT` or ignore it:

**Access:** `SELECT DISTINCTROW * FROM Orders;`

**LINQ:** `_db.Orders.Distinct()` (or just `_db.Orders` if already unique by key)

### Calculated Fields

**Access:** `[Order]+89 AS Renewal`

**C# (computed property on model):**
```csharp
public class CourtOrder
{
    public DateTime? Order { get; set; }
    public DateTime? Renewal => Order?.AddDays(89);
}
```

### True/False vs. Yes/No

Access stores boolean values as `Yes`/`No` or `True`/`False` (internally -1/0).

**Access:** `WHERE Active = True` or `WHERE Print = Yes`

**C#:** `where c.Active == true` or just `where c.Active`

## Column Names with Spaces

Access allows column names with spaces: `[First Name]`, `[Case No:]`

In EF Core, map them with `HasColumnName`:

```csharp
entity.Property(e => e.FirstName).HasColumnName("First Name");
entity.Property(e => e.CaseNo).HasColumnName("CaseNo:");
```
