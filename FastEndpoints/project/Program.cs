using FastEndpoints;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddFastEndpoints();

var app = builder.Build();

// All endpoints of the project, see Endpoints/
app.UseFastEndpoints();

app.Run();
