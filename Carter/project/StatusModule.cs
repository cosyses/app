using Carter;

namespace App;

public class StatusModule : ICarterModule
{
    public void AddRoutes(IEndpointRouteBuilder app)
    {
        app.MapGet("/", () => new { Status = "ok" });
    }
}
