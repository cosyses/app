using Demo.Data;
using FastEndpoints;
using FluentValidation;

namespace App.Endpoints;

public class ListNotes(NoteContext context) : EndpointWithoutRequest<List<Note>>
{
    public override void Configure()
    {
        Get("/api/notes");
        AllowAnonymous();
    }

    public override async Task HandleAsync(CancellationToken ct) => await SendOkAsync(await context.LatestNotesAsync(), ct);
}

public record NewNote(string? Text);

/// <summary>FastEndpoints checks a request with the validator of its type and answers with the errors</summary>
public class NewNoteValidator : Validator<NewNote>
{
    public NewNoteValidator()
    {
        RuleFor(note => note.Text).NotEmpty().MaximumLength(200);
    }
}

public class AddNote(NoteContext context) : Endpoint<NewNote>
{
    public override void Configure()
    {
        Post("/api/notes");
        AllowAnonymous();
    }

    public override async Task HandleAsync(NewNote note, CancellationToken ct)
    {
        await context.AddNoteAsync(note.Text);
        await SendResultAsync(TypedResults.StatusCode(StatusCodes.Status201Created));
    }
}
