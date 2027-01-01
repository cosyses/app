using Demo.Data;

namespace App;

[GenerateSerializer]
public record SavedNote([property: Id(0)] int Id, [property: Id(1)] string Text, [property: Id(2)] DateTime Created);

public interface INotesGrain : IGrainWithStringKey
{
    Task<List<SavedNote>> Latest();

    /// <summary>Returns false if the text is empty or too long</summary>
    Task<bool> Add(string? text);
}

/// <summary>Keeps the latest notes in memory and only reads them from the database when it starts or they change</summary>
public class NotesGrain(IServiceScopeFactory scopes) : Grain, INotesGrain
{
    private List<SavedNote> latest = [];

    public override Task OnActivateAsync(CancellationToken cancellationToken) => Load();

    public Task<List<SavedNote>> Latest() => Task.FromResult(latest);

    public async Task<bool> Add(string? text)
    {
        using (var scope = scopes.CreateScope())
        {
            if (!await scope.ServiceProvider.GetRequiredService<NoteContext>().AddNoteAsync(text))
            {
                return false;
            }
        }
        await Load();
        return true;
    }

    private async Task Load()
    {
        using var scope = scopes.CreateScope();
        var notes = await scope.ServiceProvider.GetRequiredService<NoteContext>().LatestNotesAsync();
        latest = [.. notes.Select(note => new SavedNote(note.Id, note.Text, note.Created))];
    }
}
