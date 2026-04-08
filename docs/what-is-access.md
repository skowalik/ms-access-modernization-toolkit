# What Is Microsoft Access?

> A primer for developers who've never worked with Access — especially recent CS graduates joining teams that maintain legacy government systems.

## The Short Version

**Microsoft Access** is a desktop application that combines a relational database, a form builder, a report generator, and a scripting language (VBA) into one tool. It ships with Microsoft Office and has been a staple of government IT since the early 1990s.

If you've used SQLite + a web framework + a PDF generator, imagine all of that bundled into a single `.accdb` file on someone's desktop.

## Why Should I Care?

You'll care because:

1. **Your agency probably has dozens of them.** A 2020 federal survey found that 60%+ of agencies had active Access databases running critical workflows.
2. **They're assigned to you now.** The person who built it retired.
3. **They actually work** — these apps have been doing their job for 10-20 years.
4. **They need to be modernized** — but you need to understand them first.

## The Components of an Access Application

An Access `.accdb` file is a container that holds:

### 1. Tables (Data Storage)

Just like any relational database — rows and columns with data types, primary keys, and relationships.

**But here's the twist:** Many Access apps don't actually store data locally. Instead, they use **linked tables** or **pass-through queries** to connect to SQL Server. The Access file is just the UI — the real data lives in SQL Server.

```
┌─────────────────────┐
│    Access .accdb     │
│                      │
│  ┌────────────────┐  │
│  │  Linked Table  │──┼──────► SQL Server: dbo.Customers
│  │  "Customers"   │  │
│  └────────────────┘  │
│  ┌────────────────┐  │
│  │  Linked Table  │──┼──────► SQL Server: dbo.Orders
│  │  "Orders"      │  │
│  └────────────────┘  │
│  ┌────────────────┐  │
│  │  Local Table   │  │       (Some tables are local)
│  │  "Settings"    │  │
│  └────────────────┘  │
└─────────────────────┘
```

**Why this matters for modernization:** If the data is already in SQL Server, your migration is much simpler — you only need to replace the Access front-end, not migrate the data.

### 2. Queries (Data Retrieval & Manipulation)

Access has several query types:

| Query Type | What It Does | SQL Equivalent |
|------------|-------------|----------------|
| **Select Query** | Retrieves and joins data | `SELECT ... FROM ... WHERE` |
| **Parameter Query** | Prompts the user for input, then filters | `SELECT ... WHERE col = @param` |
| **Action Query (Update)** | Modifies existing records | `UPDATE ... SET ... WHERE` |
| **Action Query (Append)** | Inserts new records | `INSERT INTO ... SELECT` |
| **Action Query (Delete)** | Removes records | `DELETE FROM ... WHERE` |
| **Crosstab Query** | Pivots data | `PIVOT` in T-SQL |
| **Pass-Through Query** | Sends raw SQL directly to SQL Server | Direct SQL execution |

Access SQL looks like standard SQL but has some quirks:

```sql
-- Access SQL quirks:
SELECT DISTINCTROW *          -- DISTINCTROW is Access-only
FROM [Table Name With Spaces] -- Brackets for names with spaces
WHERE [Date Field] > Now()    -- Now() instead of GETDATE()
  AND [Status] = True         -- True/False instead of 1/0
ORDER BY [Last Name] & ", " & [First Name]  -- & for concatenation
```

### 3. Forms (User Interface)

Forms are the UI of an Access app. They're built with a visual drag-and-drop designer — no HTML, CSS, or JavaScript.

Key form concepts:

- **Record Source**: The table or query that provides data (like a Blazor component's data binding)
- **Controls**: Text boxes, combo boxes, buttons, check boxes (like HTML form elements)
- **Subforms**: Forms embedded inside other forms (like child components)
- **Events**: `On Click`, `On Load`, `After Update` — similar to Blazor event handlers
- **Navigation**: Forms have built-in record navigation (first, previous, next, last)

A typical Access form looks like a Windows desktop dialog with text fields, dropdowns, and buttons — very different from a web page, but the concepts map directly.

### 4. Reports (Printed Output)

Reports are like forms but designed for printing. They have:

- **Headers and footers** (page-level and group-level)
- **Grouping and sorting** (like SQL `GROUP BY` + `ORDER BY`)
- **Calculated fields** (sums, counts, running totals)

In the modern world, these become printable web pages, PDF exports, or Excel downloads.

### 5. Macros (Automation)

Macros are simple action sequences — like a recipe:

```
1. Open Form "CustomerDetails"
2. Apply Filter where CustomerID = [Selected Customer]
3. Go to Record: New
```

These translate directly to C# method calls and navigation in Blazor.

### 6. VBA Modules (Business Logic)

VBA (Visual Basic for Applications) is the programming language in Access. It handles:

- Complex business logic
- Data validation
- External integrations (email, file I/O)
- Custom calculations

VBA code translates to C# service classes in the modern app.

```vb
' VBA Example
Public Sub CalculateRenewalDate()
    Dim orderDate As Date
    orderDate = Me.CourtOrderDate
    Me.RenewalDate = DateAdd("d", 89, orderDate)
End Sub
```

```csharp
// C# Equivalent
public DateTime? CalculateRenewalDate(DateTime? orderDate)
{
    return orderDate?.AddDays(89);
}
```

## Common Access Patterns in Government

You'll encounter these patterns repeatedly:

### Pattern 1: "Split Database"
The front-end (forms, queries, VBA) is in one `.accdb` file on each user's desktop. The back-end (data) is in a shared `.accdb` file on a file server — or in SQL Server.

### Pattern 2: "Switchboard"
A main menu form with buttons that open other forms — essentially a homegrown navigation system.

### Pattern 3: "Parameter Reports"
A form that collects date ranges or filter criteria, then opens a report with those parameters.

### Pattern 4: "Linked SQL Server"
Access acts purely as a front-end UI, with all data stored in SQL Server via ODBC linked tables.

## The Bottom Line

Access applications are structured surprisingly well for modernization:

- **Tables** → Entity Framework models
- **Queries** → LINQ queries in service classes
- **Forms** → Blazor components with MudBlazor
- **Reports** → Blazor pages with print/export
- **VBA** → C# service methods
- **Macros** → Button click handlers

The patterns are 1:1. The hard part isn't the technology — it's understanding the business logic buried in decades of incremental changes.
