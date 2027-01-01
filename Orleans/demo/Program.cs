using App;
using Demo.Data;
using Microsoft.AspNetCore.Antiforgery;
using Microsoft.AspNetCore.Mvc;

var builder = WebApplication.CreateBuilder(args);

// One server on this computer (ports 11111 and 30000 of localhost), several need a clustering provider
builder.UseOrleans(silo => silo.UseLocalhostClustering());
builder.Services.AddAntiforgery();
builder.AddNoteDatabase();

var app = builder.Build();

app.CreateNoteTable();
app.UseAntiforgery();

var page = new Page("Orleans demo", "Orleans", Page.VersionOf(typeof(Grain)));

app.MapGet("/", async (HttpContext http, NoteContext context, IGrainFactory grains, IAntiforgery antiforgery) =>
{
    var saved = await grains.GetGrain<INotesGrain>("demo").Latest();
    var notes = saved.Select(note => new Note { Id = note.Id, Text = note.Text, Created = note.Created }).ToList();
    return Results.Content(page.Render(context.DatabaseName(), notes, antiforgery.GetAndStoreTokens(http)), "text/html; charset=utf-8");
});

app.MapPost("/notes", async ([FromForm] string? text, IGrainFactory grains) =>
    await grains.GetGrain<INotesGrain>("demo").Add(text) ? Results.LocalRedirect("/") : Results.UnprocessableEntity());

app.MapGet("/api/notes", (IGrainFactory grains) => grains.GetGrain<INotesGrain>("demo").Latest());

app.Run();
