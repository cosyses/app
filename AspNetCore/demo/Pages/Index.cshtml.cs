using System.ComponentModel.DataAnnotations;
using App.Data;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using Microsoft.EntityFrameworkCore;

namespace App.Pages;

public class IndexModel(NoteContext context) : PageModel
{
    [BindProperty]
    [Required]
    [StringLength(200)]
    public string Text { get; set; } = "";

    public List<Note> Notes { get; private set; } = [];

    public string Database => context.Database.IsNpgsql() ? "PostgreSQL" : "SQLite";

    public async Task OnGetAsync()
    {
        await LoadAsync();
    }

    public async Task<IActionResult> OnPostAsync()
    {
        if (!ModelState.IsValid)
        {
            await LoadAsync();
            Response.StatusCode = StatusCodes.Status422UnprocessableEntity;
            return Page();
        }

        context.Notes.Add(new Note { Text = Text.Trim() });
        await context.SaveChangesAsync();
        return RedirectToPage();
    }

    private async Task LoadAsync()
    {
        Notes = await context.Notes.OrderByDescending(note => note.Id).Take(20).ToListAsync();
    }
}
