using Demo.Data;
using FastEndpoints;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddFastEndpoints();
builder.Services.AddAntiforgery();
builder.AddNoteDatabase();

var app = builder.Build();

app.CreateNoteTable();

// All endpoints of the project, see Endpoints/
app.UseAntiforgeryFE();
app.UseFastEndpoints();

app.Run();
