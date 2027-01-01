using System.ComponentModel.DataAnnotations;
using Microsoft.EntityFrameworkCore;

namespace Demo.Data;

public class Note
{
    public int Id { get; set; }

    [MaxLength(200)]
    public required string Text { get; set; }

    public DateTime Created { get; set; } = DateTime.UtcNow;
}

public class NoteContext(DbContextOptions<NoteContext> options) : DbContext(options)
{
    public DbSet<Note> Notes => Set<Note>();
}
