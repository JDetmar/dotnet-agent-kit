#!/usr/bin/env bash
# A small EF Core API with one entity and one applied migration.
set -euo pipefail
mkdir -p src/Shop.Api/Migrations
cat > src/Shop.Api/Shop.Api.csproj <<'EOF'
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
EOF
cat > src/Shop.Api/ShopDbContext.cs <<'EOF'
using Microsoft.EntityFrameworkCore;

namespace Shop.Api;

public class Customer
{
    public Guid Id { get; set; }
    public required string Email { get; set; }
}

public class ShopDbContext(DbContextOptions<ShopDbContext> options) : DbContext(options)
{
    public DbSet<Customer> Customers => Set<Customer>();
}
EOF
cat > src/Shop.Api/Migrations/20260101000000_AddCustomers.cs <<'EOF'
using Microsoft.EntityFrameworkCore.Migrations;

namespace Shop.Api.Migrations;

public partial class AddCustomers : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder) =>
        migrationBuilder.CreateTable("Customers", t => new
        {
            Id = t.Column<Guid>(nullable: false),
            Email = t.Column<string>(nullable: false),
        }, constraints: t => t.PrimaryKey("PK_Customers", x => x.Id));
}
EOF
cat > src/Shop.Api/Program.cs <<'EOF'
using Microsoft.EntityFrameworkCore;
using Shop.Api;

var builder = WebApplication.CreateBuilder(args);
builder.Services.AddDbContext<ShopDbContext>(o => o.UseNpgsql(builder.Configuration.GetConnectionString("Default")));
var app = builder.Build();
app.MapGet("/customers", (ShopDbContext db, CancellationToken ct) => db.Customers.Select(c => new { c.Id, c.Email }).ToListAsync(ct));
app.Run();
EOF
