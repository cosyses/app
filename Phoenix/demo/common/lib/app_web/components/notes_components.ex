defmodule AppWeb.NotesComponents do
  @moduledoc """
  The start page, rendered by a controller or a LiveView.
  """
  use AppWeb, :html

  attr :notes, :list, required: true
  attr :live, :boolean, default: false, doc: "whether a LiveView handles the form"
  attr :form_id, :string, default: "note", doc: "another id gives an empty form"
  attr :error, :string, default: nil

  def page(assigns) do
    ~H"""
    <h1>Phoenix demo</h1>
    <dl>
      <dt>Phoenix</dt><dd>{version(:phoenix)}</dd>
      <dt :if={@live}>LiveView</dt><dd :if={@live}>{version(:phoenix_live_view)}</dd>
      <dt>Elixir</dt><dd>{System.version()}</dd>
      <dt>Database</dt><dd>{database()}</dd>
    </dl>
    <h2>Notes</h2>
    <.form for={%{}} id={@form_id} action={~p"/notes"} phx-submit={@live && "add"}>
      <label for="text">Note</label>
      <input id="text" name="text" type="text" maxlength="200" required />
      <button>Add</button>
    </.form>
    <p :if={@error} role="alert">{@error}</p>
    <ul>
      <li :for={note <- @notes}>
        {note.text}
        <time datetime={DateTime.to_iso8601(note.inserted_at)}>
          {Calendar.strftime(note.inserted_at, "%Y-%m-%d %H:%M")}
        </time>
      </li>
      <li :if={@notes == []}>No notes yet.</li>
    </ul>
    """
  end

  defp version(app), do: to_string(Application.spec(app, :vsn))

  defp database do
    case Module.split(App.Repo.__adapter__()) do
      ["Ecto", "Adapters", "Postgres"] -> "PostgreSQL"
      ["Ecto", "Adapters", "SQLite3"] -> "SQLite"
      other -> List.last(other)
    end
  end
end
