using Carter;
using Demo.Data;
using FluentValidation;
using Microsoft.AspNetCore.Antiforgery;
using Microsoft.AspNetCore.Mvc;

namespace App;

public record NewNote(string? Text);

/// <summary>Carter checks the body of a request with the validator of its type</summary>
public class NewNoteValidator : AbstractValidator<NewNote>
{
    public NewNoteValidator()
    {
        RuleFor(note => note.Text).NotEmpty().MaximumLength(200);
    }
}

public class NotesModule : ICarterModule
{
    private static readonly Page Page = new("Carter demo", "Carter", Page.VersionOf(typeof(ICarterModule)));

    public void AddRoutes(IEndpointRouteBuilder app)
    {
        app.MapGet("/", async (HttpContext http, NoteContext context, IAntiforgery antiforgery) =>
            Results.Content(
                Page.Render(context.DatabaseName(), await context.LatestNotesAsync(), antiforgery.GetAndStoreTokens(http)),
                "text/html; charset=utf-8"));

        app.MapPost("/notes", async ([FromForm] string? text, NoteContext context) =>
            await context.AddNoteAsync(text) ? Results.LocalRedirect("/") : Results.UnprocessableEntity());

        app.MapGet("/api/notes", (NoteContext context) => context.LatestNotesAsync());

        app.MapPost<NewNote>("/api/notes", async (NewNote note, NoteContext context) =>
            await context.AddNoteAsync(note.Text) ? Results.StatusCode(StatusCodes.Status201Created) : Results.UnprocessableEntity());
    }
}
