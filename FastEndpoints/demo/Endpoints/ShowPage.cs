using Demo.Data;
using FastEndpoints;
using Microsoft.AspNetCore.Antiforgery;

namespace App.Endpoints;

public class ShowPage(NoteContext context, IAntiforgery antiforgery) : EndpointWithoutRequest
{
    private static readonly Page Page = new("FastEndpoints demo", "FastEndpoints", Page.VersionOf(typeof(IEndpoint)));

    public override void Configure()
    {
        Get("/");
        AllowAnonymous();
    }

    public override async Task HandleAsync(CancellationToken ct)
    {
        var token = antiforgery.GetAndStoreTokens(HttpContext);
        var content = Page.Render(context.DatabaseName(), await context.LatestNotesAsync(), token);
        await Send.StringAsync(content, contentType: "text/html; charset=utf-8", cancellation: ct);
    }
}
