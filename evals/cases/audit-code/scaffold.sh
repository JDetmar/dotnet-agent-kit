#!/usr/bin/env bash
# An API with four planted defects that compile cleanly: a captive DbContext, two
# queries at once on one context, fire-and-forget work, and a check-then-write race.
set -euo pipefail
mkdir -p src/Shop.Api
cat > Shop.slnx <<'XML'
<Solution>
  <Project Path="src/Shop.Api/Shop.Api.csproj" />
</Solution>
XML
cat > src/Shop.Api/Shop.Api.csproj <<'XML'
<Project Sdk="Microsoft.NET.Sdk.Web">
  <PropertyGroup>
    <TargetFramework>net10.0</TargetFramework>
    <Nullable>enable</Nullable>
    <ImplicitUsings>enable</ImplicitUsings>
  </PropertyGroup>
  <ItemGroup>
    <PackageReference Include="Npgsql.EntityFrameworkCore.PostgreSQL" Version="10.0.0" />
  </ItemGroup>
</Project>
XML
cat > src/Shop.Api/ShopDbContext.cs <<'CS'
using Microsoft.EntityFrameworkCore;

namespace Shop.Api;

public sealed class ShopDbContext(DbContextOptions<ShopDbContext> options) : DbContext(options)
{
    public DbSet<Product> Products => Set<Product>();
    public DbSet<Order> Orders => Set<Order>();
}

public sealed class Product
{
    public Guid Id { get; set; }
    public decimal Price { get; set; }
    public int Stock { get; set; }
}

public sealed class Order
{
    public Guid Id { get; set; }
    public Guid ProductId { get; set; }
    public decimal Total { get; set; }
}
CS
cat > src/Shop.Api/PriceCache.cs <<'CS'
using System.Collections.Concurrent;

namespace Shop.Api;

public sealed class PriceCache(ShopDbContext db)
{
    private readonly ConcurrentDictionary<Guid, decimal> _prices = new();

    public async Task<decimal?> GetAsync(Guid productId, CancellationToken ct)
    {
        if (_prices.TryGetValue(productId, out var cached))
        {
            return cached;
        }

        var product = await db.Products.FindAsync([productId], ct);
        if (product is null)
        {
            return null;
        }

        _prices[productId] = product.Price;
        return product.Price;
    }
}
CS
cat > src/Shop.Api/DashboardService.cs <<'CS'
using Microsoft.EntityFrameworkCore;

namespace Shop.Api;

public sealed record Dashboard(int Orders, decimal Revenue);

public sealed class DashboardService(ShopDbContext db)
{
    public async Task<Dashboard> GetAsync(CancellationToken ct)
    {
        var orders = db.Orders.CountAsync(ct);
        var revenue = db.Orders.SumAsync(o => o.Total, ct);
        await Task.WhenAll(orders, revenue);
        return new Dashboard(await orders, await revenue);
    }
}
CS
cat > src/Shop.Api/OrderService.cs <<'CS'
using Microsoft.EntityFrameworkCore;

namespace Shop.Api;

public interface IReceiptSender
{
    Task SendAsync(Guid orderId, CancellationToken ct);
}

public sealed class ReceiptSender(ShopDbContext db, ILogger<ReceiptSender> logger) : IReceiptSender
{
    public async Task SendAsync(Guid orderId, CancellationToken ct)
    {
        var order = await db.Orders.AsNoTracking().SingleAsync(o => o.Id == orderId, ct);
        logger.LogInformation("Receipt sent for order {OrderId}", order.Id);
    }
}

public sealed class OrderService(ShopDbContext db, PriceCache prices, IReceiptSender receipts)
{
    public async Task<Guid?> PlaceAsync(Guid productId, CancellationToken ct)
    {
        var product = await db.Products.FirstOrDefaultAsync(p => p.Id == productId, ct);
        var price = await prices.GetAsync(productId, ct);
        if (product is null || price is null || product.Stock <= 0)
        {
            return null;
        }

        product.Stock--;
        var order = new Order { Id = Guid.CreateVersion7(), ProductId = productId, Total = price.Value };
        db.Orders.Add(order);
        await db.SaveChangesAsync(ct);

        _ = Task.Run(() => receipts.SendAsync(order.Id, CancellationToken.None), CancellationToken.None);
        return order.Id;
    }
}
CS
cat > src/Shop.Api/Program.cs <<'CS'
using Microsoft.EntityFrameworkCore;
using Shop.Api;

var builder = WebApplication.CreateBuilder(args);
builder.Services.AddDbContext<ShopDbContext>(o => o.UseNpgsql(builder.Configuration.GetConnectionString("Shop")));
builder.Services.AddSingleton<PriceCache>();
builder.Services.AddScoped<DashboardService>();
builder.Services.AddScoped<OrderService>();
builder.Services.AddScoped<IReceiptSender, ReceiptSender>();
var app = builder.Build();
app.MapGet("/dashboard", (DashboardService dashboard, CancellationToken ct) => dashboard.GetAsync(ct));
app.MapPost("/orders/{productId:guid}", async (Guid productId, OrderService orders, CancellationToken ct) =>
    await orders.PlaceAsync(productId, ct) is { } id ? Results.Created($"/orders/{id}", null) : Results.Conflict());
app.Run();
CS
