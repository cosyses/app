var builder = WebApplication.CreateBuilder(args);

// Telemetry, health checks and service discovery, see ServiceDefaults/Extensions.cs
builder.AddServiceDefaults();

var app = builder.Build();

app.MapDefaultEndpoints();
app.MapGet("/", () => new { Status = "ok" });

app.Run();
