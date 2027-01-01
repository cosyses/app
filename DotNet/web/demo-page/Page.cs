using System.Reflection;
using System.Text.Encodings.Web;
using Demo.Data;
using Microsoft.AspNetCore.Antiforgery;

namespace App;

/// <summary>The start page of the demo, an API with a separate frontend does not need it</summary>
/// <param name="Title">Title of the page</param>
/// <param name="Framework">Name of the framework</param>
/// <param name="Version">Version of the framework</param>
/// <param name="Api">Address of the notes as JSON</param>
public record Page(string Title, string Framework, string Version, string? Api = "/api/notes")
{
    /// <summary>Version of the package a type comes from, without the commit some add with a + or a space</summary>
    public static string VersionOf(Type type) =>
        type.Assembly.GetCustomAttribute<AssemblyInformationalVersionAttribute>()?.InformationalVersion.Split('+', ' ')[0].TrimEnd('.') ?? "unknown";

    public string Render(string database, IReadOnlyCollection<Note> notes, AntiforgeryTokenSet token)
    {
        var html = HtmlEncoder.Default;
        var items = notes.Count == 0
            ? "<li>No notes yet.</li>"
            : string.Concat(notes.Select(note => $"<li>{html.Encode(note.Text)} <time>{note.Created:d MMM yyyy, HH:mm}</time></li>"));
        var api = Api == null ? "" : $"""<p><a href="{Api}">The notes as JSON</a></p>""";

        return $"""
            <!doctype html>
            <html lang="en">
            <head>
              <meta charset="utf-8">
              <meta name="viewport" content="width=device-width, initial-scale=1">
              <title>{Title}</title>
            </head>
            <body>
              <h1>{Title}</h1>
              <dl>
                <dt>{Framework}</dt><dd>{Version}</dd>
                <dt>.NET</dt><dd>{Environment.Version}</dd>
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
              {api}
            </body>
            </html>
            """;
    }
}
