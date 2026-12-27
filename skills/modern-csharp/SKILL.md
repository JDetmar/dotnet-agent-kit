---
name: modern-csharp
description: >
  Modern C# for .NET 10 and C# 14: primary constructors, collection expressions,
  field keyword, extension members, records, pattern matching, spans, raw string
  literals. Use for any new C# code, "modern C#", "C# 14", "primary
  constructor", "collection expression", or modernizing old code. Do NOT use for
  DI registration (use dependency-injection), error handling (use
  error-handling), or finding defects in existing code (use
  dotnet-audit).
---

# Modern C# (C# 14 / .NET 10)

## Core Principles

1. **Use the newest stable features** — C# 14 is the target. Prefer language-level constructs over library workarounds.
2. **Readability over cleverness** — Pattern matching and expression-bodied members improve readability when used appropriately; deeply nested patterns do not.
3. **Value types where possible** — Prefer `record struct`, `Span<T>`, and stack allocation to reduce GC pressure.
4. **Immutability by default** — Use `record`, `readonly`, `init`, and `required` to make illegal states unrepresentable.

## Patterns

### Well-Known Features Quick Reference

| Feature | Usage | Example |
|---------|-------|---------|
| Primary constructors | DI injection, eliminate field assignments | `public class OrderService(IOrderRepo repo, TimeProvider clock) { }` |
| Collection expressions | `[]` for all collection types + spread | `List<string> names = ["Alice", "Bob"];` / `int[] all = [..a, ..b, 99];` |
| Records | DTOs, value objects, immutable data | `public record CreateOrderRequest(string CustomerId, List<OrderItem> Items);` |
| `readonly record struct` | Small stack-allocated value types | `public readonly record struct Money(decimal Amount, string Currency);` |
| Pattern matching | Switch expressions, list/property patterns | `order switch { { Total: > 1000 } => "Premium", _ => "Standard" };` |
| List patterns | Deconstruct arrays/lists | `items switch { [] => "Empty", [var x] => $"One: {x}", [var f, .., var l] => $"{f}..{l}" };` |
| `Span<T>` | Zero-allocation slicing | `ReadOnlySpan<char> trimmed = input.Trim(); int.TryParse(trimmed[4..], out id);` |
| Raw string literals | Multi-line SQL, JSON, XML | `var sql = """ SELECT ... """;` / interpolated: `$$""" {"id": "{{id}}"} """;` |
| `required` members | Enforce initialization | `public required string ConnectionString { get; init; }` |
| `is` pattern + extraction | Null/type/property check | `if (result is { IsSuccess: true, Value: var order }) { ... }` |

### The `field` Keyword (C# 14)

Access the auto-generated backing field in property accessors without declaring it manually.

```csharp
// GOOD — field keyword for validation in auto-property
public class Product
{
    public string Name
    {
        get => field;
        set => field = value?.Trim() ?? throw new ArgumentNullException(nameof(value));
    }

    public decimal Price
    {
        get => field;
        set => field = value >= 0 ? value : throw new ArgumentOutOfRangeException(nameof(value));
    }
}
```

#### Lazy Initialization with `field`

```csharp
public class ProductCatalog
{
    // Lazy-load on first access — no manual Lazy<T> or backing field
    public IReadOnlyList<Product> Products
    {
        get => field ??= LoadProducts();
    }

    private static List<Product> LoadProducts() => /* expensive load */;
}
```

#### Change Notification with `field`

```csharp
// INotifyPropertyChanged without manual backing fields
public class OrderViewModel : INotifyPropertyChanged
{
    public event PropertyChangedEventHandler? PropertyChanged;

    public string CustomerName
    {
        get => field;
        set
        {
            if (field == value) return;
            field = value;
            PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(nameof(CustomerName)));
        }
    } = "";

    public decimal Total
    {
        get => field;
        set
        {
            if (field == value) return;
            field = value;
            PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(nameof(Total)));
        }
    }
}
```

### Extension Members (C# 14)

C# 14 adds `extension` blocks inside static classes. Unlike classic extension methods, they support extension **properties** and **static** extension members — the receiver is declared once for the whole block.

```csharp
// GOOD — extension block (shipped C# 14 syntax)
public static class OrderExtensions
{
    extension(Order order)
    {
        public decimal TotalWithTax => order.Total * 1.2m;

        public bool IsHighValue => order.Total > 1000m;

        public string ToSummary() =>
            $"Order #{order.Id}: {order.Total:C} ({order.Items.Count} items)";
    }

    // Static extension members use the type (no receiver instance)
    extension(Order)
    {
        public static Order Empty => Order.Create("none", [], DateTimeOffset.MinValue);
    }
}

// Callers see them as if declared on Order
if (order.IsHighValue) { /* ... */ }
```

Classic `this`-parameter extension methods still work and coexist — use extension blocks when you need properties or several members on the same receiver.

### Null Safety

Nullable reference types are only as good as the annotations. State what can be missing,
and check it once, where data enters.

```csharp
// The compiler makes every caller supply Email; Phone is honestly optional
public sealed record ContactRequest
{
    public required string Email { get; init; }
    public string? Phone { get; init; }
}

// Tell the compiler what a guard proves, instead of writing ! at every call site
public static bool TryNormalize([NotNullWhen(true)] string? input, [NotNullWhen(true)] out string? email)
{
    email = string.IsNullOrWhiteSpace(input) ? null : input.Trim().ToLowerInvariant();
    return email is not null;
}
```

JSON input can still put `null` in a non-nullable property. Set
`JsonSerializerOptions.RespectNullableAnnotations`, or validate.

### Async and Disposal

```csharp
// await inside the using block: returning the task would dispose the stream first
public static async Task<Invoice?> ReadAsync(string path, CancellationToken ct)
{
    await using var stream = File.OpenRead(path);
    return await JsonSerializer.DeserializeAsync<Invoice>(stream, cancellationToken: ct);
}

// Bounded parallelism, with the token passed on
public static Task ReadAllAsync(IEnumerable<string> paths, CancellationToken ct) =>
    Parallel.ForEachAsync(paths, new ParallelOptions { MaxDegreeOfParallelism = 8, CancellationToken = ct },
        async (path, token) => await ReadAsync(path, token));
```

`skills/dotnet-audit/references/code.md` lists the async, lifetime, EF Core and null
mistakes that compile cleanly, with how each one fails.

### C# 15 (requires net11.0)

> **Requires `net11.0` / C# 15.** Do not generate these in `net10.0` projects; they will not compile. C# 14 stays the baseline. Move to net11.0 only when you need unions or runtime async (see `knowledge/dotnet-whats-new.md`).

#### Union types

A `union` declares a closed set of case types with implicit conversions and exhaustive `switch`.

```csharp
// BAD (net11.0) — open hierarchy, switch needs a default arm that hides new cases
public abstract record Pet;
public sealed record Cat(string Name) : Pet;
public sealed record Dog(string Name) : Pet;
string Describe(Pet p) => p switch { Cat c => c.Name, Dog d => d.Name, _ => "?" };

// GOOD (net11.0) — union; compiler checks the switch is exhaustive
public union Pet(Cat, Dog, Bird);
string Describe(Pet p) => p switch { Cat c => c.Name, Dog d => d.Name, Bird b => b.Name };
```

System.Text.Json supports C# unions in .NET 11. For expected failures, prefer a union over exceptions (see the error-handling rules).

#### `closed` hierarchies

Use `closed` when cases need shared members or state that a union cannot carry. Direct descendants are fixed at compile time, so switches need no default arm.

```csharp
// GOOD (net11.0)
public closed record PaymentResult;
public sealed record Paid(string Receipt) : PaymentResult;
public sealed record Declined(string Reason) : PaymentResult;
```

#### Extension indexers

```csharp
// GOOD (net11.0) — indexer in an extension block
public static class QueueExtensions
{
    extension<T>(IReadOnlyList<T> list)
    {
        public T this[Index i] => list[i.GetOffset(list.Count)];
    }
}
```

#### Collection expression arguments

```csharp
// BAD — must fall back to a constructor to set capacity or comparer
var names = new HashSet<string>(StringComparer.OrdinalIgnoreCase) { "a", "b" };

// GOOD (net11.0) — arguments go inside the collection expression
HashSet<string> names = [with(StringComparer.OrdinalIgnoreCase), "a", "b"];
```

C# 15 also adds labeled `break` / `continue` for leaving an outer loop without flag variables.

## Anti-patterns

### Don't Use Obsolete Patterns When Modern Alternatives Exist

```csharp
// BAD — manual backing field when field keyword works
private string _name;
public string Name
{
    get => _name;
    set => _name = value ?? throw new ArgumentNullException();
}

// BAD — old-style collection initialization
var list = new List<int>() { 1, 2, 3 };

// BAD — Tuple instead of record for domain types
(string Name, decimal Price) product = ("Widget", 9.99m);
// GOOD — record
public record Product(string Name, decimal Price);
```

### Don't Over-pattern-match

```csharp
// BAD — deeply nested pattern that's hard to read
if (order is { Customer: { Address: { Country: { Code: "US" } } } })

// GOOD — extract to a clear method or use sequential checks
if (order.Customer.Address.Country.Code == "US")
```

### Don't Use `var` When the Type Is Not Obvious

```csharp
// BAD — what type is this?
var result = Process(order);

// GOOD — explicit type when not obvious
Result<Order> result = Process(order);
// Also GOOD — var is fine when type is apparent
var orders = new List<Order>();
```

## Decision Guide

| Scenario | Recommendation |
|----------|---------------|
| DTO / API contract | `record` (reference type) |
| Small value object (2-3 fields) | `readonly record struct` |
| Service with DI | Primary constructor |
| Collection creation | Collection expression `[]` |
| Property with validation | `field` keyword |
| Multi-line string (SQL, JSON) | Raw string literal `"""` |
| Slicing strings/arrays | `Span<T>` |
| Type checking + extraction | Pattern matching with `is` / `switch` |
| Enforced initialization | `required` modifier |
| A value that may be missing | Nullable type, checked once at the boundary; never `!` to silence a warning |
| Many async calls over a list | `Parallel.ForEachAsync` with a limit, not an unbounded `Task.WhenAll` |
| Adding methods to external types | Extension members |
| Closed set of cases (net11.0 only) | C# 15 `union` or `closed` hierarchy |
