defmodule AppWeb.NotesLive do
  @moduledoc """
  The start page, which shows new notes in all open browsers.
  """
  use AppWeb, :live_view

  alias App.Notes

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: Notes.subscribe()

    {:ok, assign(socket, notes: Notes.latest(), added: 0, error: nil)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <AppWeb.NotesComponents.page notes={@notes} live form_id={"note-#{@added}"} error={@error} />
    """
  end

  @impl true
  def handle_event("add", params, socket) do
    case Notes.add(Map.take(params, ["text"])) do
      {:ok, _note} ->
        {:noreply, socket |> update(:added, &(&1 + 1)) |> assign(error: nil)}

      {:error, _changeset} ->
        {:noreply, assign(socket, error: "A note has 1 to 200 characters")}
    end
  end

  @impl true
  def handle_info(:notes_changed, socket) do
    {:noreply, assign(socket, notes: Notes.latest())}
  end
end
