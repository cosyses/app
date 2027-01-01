using Demo.Data;
using FastEndpoints;

namespace App.Endpoints;

public class NoteForm
{
    public string? Text { get; set; }
}

public class SendForm(NoteContext context) : Endpoint<NoteForm>
{
    public override void Configure()
    {
        Post("/notes");
        AllowAnonymous();
        AllowFormData(urlEncoded: true);
        EnableAntiforgery();
    }

    public override async Task HandleAsync(NoteForm form, CancellationToken ct)
    {
        if (await context.AddNoteAsync(form.Text))
        {
            await Send.RedirectAsync("/");
        }
        else
        {
            await Send.StringAsync("A note has 1 to 200 characters.", StatusCodes.Status422UnprocessableEntity, cancellation: ct);
        }
    }
}
