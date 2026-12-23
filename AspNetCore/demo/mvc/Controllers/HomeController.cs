using System.Diagnostics;
using App.Models;
using Demo.Data;
using Microsoft.AspNetCore.Mvc;

namespace App.Controllers;

public class HomeController(NoteContext context) : Controller
{
    public async Task<IActionResult> Index()
    {
        return View(new NotesViewModel(context.DatabaseName(), await context.LatestNotesAsync()));
    }

    [HttpPost("/notes")]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Add(string? text)
    {
        if (await context.AddNoteAsync(text))
        {
            return RedirectToAction(nameof(Index));
        }

        ModelState.AddModelError(nameof(NotesViewModel.Text), "A note has 1 to 200 characters.");
        Response.StatusCode = StatusCodes.Status422UnprocessableEntity;
        return View(nameof(Index), new NotesViewModel(context.DatabaseName(), await context.LatestNotesAsync(), text));
    }

    public IActionResult Privacy()
    {
        return View();
    }

    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Error()
    {
        return View(new ErrorViewModel { RequestId = Activity.Current?.Id ?? HttpContext.TraceIdentifier });
    }
}
