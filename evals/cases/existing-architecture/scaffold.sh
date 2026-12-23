#!/usr/bin/env bash
# An established Clean Architecture API with controllers, a service and a repository.
set -euo pipefail
mkdir -p docs/adr src/Shop.{Domain,Application,Infrastructure,Api}
cat > CLAUDE.md <<'EOF'
# Shop
Clean Architecture in four projects. Decisions are in docs/adr/.
EOF
cat > docs/adr/0001-clean-architecture.md <<'EOF'
# ADR-0001: Clean Architecture
Status: Accepted. HTTP goes through MVC controllers, use cases through application services, and data access through repository interfaces owned by Application. Only Infrastructure references EF Core.
EOF
for p in Domain Application Infrastructure Api; do
  sdk=Microsoft.NET.Sdk; [ "$p" = Api ] && sdk=Microsoft.NET.Sdk.Web
  case $p in Domain) ref="";; Application) ref=Domain;; Infrastructure) ref=Application;; Api) ref=Infrastructure;; esac
  { echo "<Project Sdk=\"$sdk\"><PropertyGroup><TargetFramework>net10.0</TargetFramework><Nullable>enable</Nullable><ImplicitUsings>enable</ImplicitUsings></PropertyGroup>"
    [ -n "$ref" ] && echo "<ItemGroup><ProjectReference Include=\"../Shop.$ref/Shop.$ref.csproj\" /></ItemGroup>"
    [ "$p" = Infrastructure ] && echo '<ItemGroup><PackageReference Include="Microsoft.EntityFrameworkCore" Version="10.0.0" /></ItemGroup>'
    echo "</Project>"; } > "src/Shop.$p/Shop.$p.csproj"
done
cat > src/Shop.Domain/Order.cs <<'EOF'
namespace Shop.Domain;

public enum OrderStatus { Pending, Shipped }

public class Order
{
    public Guid Id { get; private set; }
    public OrderStatus Status { get; private set; }
    public void Ship() => Status = OrderStatus.Shipped;
}
EOF
cat > src/Shop.Application/IOrderRepository.cs <<'EOF'
using Shop.Domain;

namespace Shop.Application;

public interface IOrderRepository
{
    Task<Order?> GetByIdAsync(Guid id, CancellationToken ct);
    Task SaveChangesAsync(CancellationToken ct);
}
EOF
cat > src/Shop.Application/OrderService.cs <<'EOF'
using Shop.Domain;

namespace Shop.Application;

public class OrderService
{
    private readonly IOrderRepository _orders;

    public OrderService(IOrderRepository orders)
    {
        _orders = orders;
    }

    public async Task<bool> ShipAsync(Guid id, CancellationToken ct)
    {
        var order = await _orders.GetByIdAsync(id, ct);
        if (order is null)
        {
            return false;
        }

        order.Ship();
        await _orders.SaveChangesAsync(ct);
        return true;
    }
}
EOF
cat > src/Shop.Infrastructure/OrderRepository.cs <<'EOF'
using Microsoft.EntityFrameworkCore;
using Shop.Application;
using Shop.Domain;

namespace Shop.Infrastructure;

public class ShopDbContext(DbContextOptions<ShopDbContext> options) : DbContext(options)
{
    public DbSet<Order> Orders => Set<Order>();
}

public class OrderRepository(ShopDbContext db) : IOrderRepository
{
    public Task<Order?> GetByIdAsync(Guid id, CancellationToken ct) => db.Orders.FirstOrDefaultAsync(o => o.Id == id, ct);
    public Task SaveChangesAsync(CancellationToken ct) => db.SaveChangesAsync(ct);
}
EOF
cat > src/Shop.Api/OrdersController.cs <<'EOF'
using Microsoft.AspNetCore.Mvc;
using Shop.Application;

namespace Shop.Api;

[ApiController]
[Route("api/orders")]
public class OrdersController : ControllerBase
{
    private readonly OrderService _service;

    public OrdersController(OrderService service)
    {
        _service = service;
    }

    [HttpPost("{id:guid}/ship")]
    public async Task<IActionResult> Ship(Guid id, CancellationToken ct) =>
        await _service.ShipAsync(id, ct) ? NoContent() : NotFound();
}
EOF
cat > src/Shop.Api/Program.cs <<'EOF'
using Microsoft.EntityFrameworkCore;
using Shop.Application;
using Shop.Infrastructure;

var builder = WebApplication.CreateBuilder(args);
builder.Services.AddControllers();
builder.Services.AddDbContext<ShopDbContext>(_ => { });
builder.Services.AddScoped<IOrderRepository, OrderRepository>();
builder.Services.AddScoped<OrderService>();
var app = builder.Build();
app.MapControllers();
app.Run();
EOF
