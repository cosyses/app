using FastEndpoints;

namespace App.Endpoints;

public record StatusResponse(string Status);

public class ShowStatus : EndpointWithoutRequest<StatusResponse>
{
    public override void Configure()
    {
        Get("/");
        AllowAnonymous();
    }

    public override Task HandleAsync(CancellationToken ct) => Send.OkAsync(new StatusResponse("ok"), ct);
}
