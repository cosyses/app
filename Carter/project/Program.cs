using Carter;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddCarter();

var app = builder.Build();

// The routes of all modules, see StatusModule.cs
app.MapCarter();

app.Run();
