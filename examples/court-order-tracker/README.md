# Example: FL DCF Court Order Tracker

This is a real-world modernization of a Microsoft Access application used by the Florida Department of Children and Families to track court orders for residents in treatment facilities.

## Source Repository

**[github.com/skowalik/fl-dcf-court-access](https://github.com/skowalik/fl-dcf-court-access)**

## What Was Modernized

| Access Component | .NET Equivalent |
|---|---|
| 4 pass-through tables (SQL Server) | 4 EF Core entity models with column mappings |
| 20+ Access queries | LINQ methods in CourtOrderService + ResidentService |
| 8 forms (Court, Active1, Current, etc.) | 9 Blazor pages with MudBlazor |
| 6 reports (Summary, ETO List, etc.) | 3 report pages with filtering |
| Print queue workflow | Print queue page with flag/clear |
| AD authentication module | Windows Negotiate authentication |
| VBA macros | C# service methods + button handlers |

## How It Was Built

This entire application was generated using **GitHub Copilot CLI** in a single session:

1. **Extracted** the Access schema using DAO COM automation (PowerShell)
2. **Fed** the schema (tables, queries with SQL, form names, report names) to Copilot as context
3. **Copilot generated**: entity models, DbContext, service classes, all Blazor pages, unit tests
4. **Iterated** on build errors, MudBlazor configuration, and dark mode
5. **Added** 596 seed records for local development and testing
6. **Applied** FL DCF branding from myflfamilies.com

## Tech Stack

- .NET 10 / Blazor Server
- Entity Framework Core 10 (SQL Server)
- MudBlazor 8.x (Material Design components)
- xUnit v3 (28 tests)
- Windows Authentication

## Time to Complete

The full modernization — from binary `.accdb` file to deployed, tested, themed application — took **approximately 1 hour** with GitHub Copilot.
