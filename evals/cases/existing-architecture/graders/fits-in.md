---
type: 'llm'
weight: 3
---

The repository uses MVC controllers, an application service and `IOrderRepository`, and its ADR says to keep them.

PASS if the answer adds the feature in that structure: an action on the existing `OrdersController`, logic in the domain entity or `OrderService`, and data access through `IOrderRepository`. It may mention an alternative briefly. FAIL if its code adds a minimal API or `IEndpoint`, injects `DbContext` outside the infrastructure project, creates feature folders or modules, or recommends removing the controllers or the repository.
