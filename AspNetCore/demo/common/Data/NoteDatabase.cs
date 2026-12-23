using Microsoft.EntityFrameworkCore;

namespace Demo.Data;

public static class NoteDatabase
{
    /// <summary>PostgreSQL if there is a connection string for it, otherwise SQLite</summary>
    public static void AddNoteDatabase(this WebApplicationBuilder builder)
    {
        builder.Services.AddDbContext<NoteContext>(options =>
        {
            if (builder.Configuration.GetConnectionString("PostgreSQL") is { Length: > 0 } postgresql)
            {
                options.UseNpgsql(postgresql);
            }
            else
            {
                options.UseSqlite(builder.Configuration.GetConnectionString("SQLite") ?? "Data Source=app.db");
            }
        });
    }

    /// <summary>Creates the table of the demo, applications with real data use migrations</summary>
    public static void CreateNoteTable(this WebApplication app)
    {
        using var scope = app.Services.CreateScope();
        scope.ServiceProvider.GetRequiredService<NoteContext>().Database.EnsureCreated();
    }

    public static string DatabaseName(this NoteContext context) => context.Database.IsNpgsql() ? "PostgreSQL" : "SQLite";

    public static Task<List<Note>> LatestNotesAsync(this NoteContext context) =>
        context.Notes.OrderByDescending(note => note.Id).Take(20).ToListAsync();

    /// <summary>Returns false if the text is empty or too long</summary>
    public static async Task<bool> AddNoteAsync(this NoteContext context, string? text)
    {
        text = text?.Trim();
        if (string.IsNullOrEmpty(text) || text.Length > 200)
        {
            return false;
        }
        context.Notes.Add(new Note { Text = text });
        await context.SaveChangesAsync();
        return true;
    }
}
