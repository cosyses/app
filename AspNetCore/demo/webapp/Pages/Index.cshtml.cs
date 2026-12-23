using Demo.Data;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace App.Pages;

public class IndexModel(NoteContext context) : PageModel
{
    [BindProperty]
    public string? Text { get; set; }

    public List<Note> Notes { get; private set; } = [];

    public string Database => context.DatabaseName();

    public async Task OnGetAsync()
    {
        Notes = await context.LatestNotesAsync();
    }

    public async Task<IActionResult> OnPostAsync()
    {
        if (await context.AddNoteAsync(Text))
        {
            return RedirectToPage();
        }

        ModelState.AddModelError(nameof(Text), "A note has 1 to 200 characters.");
        Response.StatusCode = StatusCodes.Status422UnprocessableEntity;
        Notes = await context.LatestNotesAsync();
        return Page();
    }
}
