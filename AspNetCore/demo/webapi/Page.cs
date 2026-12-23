using System.Text.Encodings.Web;
using Demo.Data;
using Microsoft.AspNetCore.Antiforgery;

namespace App;

/// <summary>The start page of the demo, an API with a separate frontend does not need it</summary>
public static class Page
{
    public static string Render(string database, List<Note> notes, AntiforgeryTokenSet token)
    {
        var html = HtmlEncoder.Default;
        var items = notes.Count == 0
            ? "<li>No notes yet.</li>"
            : string.Concat(notes.Select(note => $"<li>{html.Encode(note.Text)} <time>{note.Created:d MMM yyyy, HH:mm}</time></li>"));

        return $"""
            <!doctype html>
            <html lang="en">
            <head>
              <meta charset="utf-8">
              <meta name="viewport" content="width=device-width, initial-scale=1">
              <title>Minimal API demo</title>
            </head>
            <body>
              <h1>Minimal API demo</h1>
              <dl>
                <dt>ASP.NET Core</dt><dd>{Environment.Version}</dd>
                <dt>Database</dt><dd>{database}</dd>
              </dl>
              <h2>Notes</h2>
              <form action="/notes" method="post">
                <input name="{token.FormFieldName}" type="hidden" value="{html.Encode(token.RequestToken ?? "")}">
                <label for="text">Note</label>
                <input id="text" name="text" type="text" maxlength="200" required>
                <button>Add</button>
              </form>
              <ul>{items}</ul>
              <p><a href="/api/notes">The notes as JSON</a></p>
            </body>
            </html>
            """;
    }
}
