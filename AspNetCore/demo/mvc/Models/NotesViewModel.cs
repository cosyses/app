using Demo.Data;

namespace App.Models;

public record NotesViewModel(string Database, List<Note> Notes, string? Text = null);
