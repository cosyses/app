using App;
using Demo.Data;
using Microsoft.AspNetCore.Antiforgery;
using Microsoft.AspNetCore.Mvc;

var builder = WebApplication.CreateBuilder(args);

// Telemetry, health checks and service discovery, see ServiceDefaults/Extensions.cs
builder.AddServiceDefaults();
builder.Services.AddAntiforgery();
builder.AddNoteDatabase();

if (!string.IsNullOrEmpty(builder.Configuration.GetConnectionString("PostgreSQL")))
{
    // Adds the database to the health checks and its queries to the traces in the dashboard
    builder.EnrichNpgsqlDbContext<NoteContext>();
}

var app = builder.Build();

app.CreateNoteTable();
app.UseAntiforgery();
app.MapDefaultEndpoints();

var page = new Page("Aspire demo", "Aspire", Page.VersionOf(typeof(AspireEFPostgreSqlExtensions)));

app.MapGet("/", async (HttpContext http, NoteContext context, IAntiforgery antiforgery) =>
    Results.Content(
        page.Render(context.DatabaseName(), await context.LatestNotesAsync(), antiforgery.GetAndStoreTokens(http)),
        "text/html; charset=utf-8"));

app.MapPost("/notes", async ([FromForm] string? text, NoteContext context) =>
    await context.AddNoteAsync(text) ? Results.LocalRedirect("/") : Results.UnprocessableEntity());

app.MapGet("/api/notes", (NoteContext context) => context.LatestNotesAsync());

app.Run();
