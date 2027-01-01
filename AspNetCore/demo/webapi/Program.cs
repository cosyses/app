using App;
using Demo.Data;
using Microsoft.AspNetCore.Antiforgery;
using Microsoft.AspNetCore.Mvc;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddOpenApi();
builder.Services.AddAntiforgery();
builder.AddNoteDatabase();

var app = builder.Build();

app.CreateNoteTable();

// The description of the API: /openapi/v1.json
if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();
}

app.UseAntiforgery();

var page = new Page("Minimal API demo", "ASP.NET Core", Environment.Version.ToString());

app.MapGet("/", async (HttpContext http, NoteContext context, IAntiforgery antiforgery) =>
    Results.Content(
        page.Render(context.DatabaseName(), await context.LatestNotesAsync(), antiforgery.GetAndStoreTokens(http)),
        "text/html; charset=utf-8"))
    .ExcludeFromDescription();

app.MapPost("/notes", async ([FromForm] string? text, NoteContext context) =>
    await context.AddNoteAsync(text) ? Results.LocalRedirect("/") : Results.UnprocessableEntity())
    .ExcludeFromDescription();

app.MapGet("/api/notes", (NoteContext context) => context.LatestNotesAsync());

app.Run();
