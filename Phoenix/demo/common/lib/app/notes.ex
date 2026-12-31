defmodule App.Notes do
  @moduledoc """
  The notes of the start page.
  """

  import Ecto.Query, only: [from: 2]

  alias App.Notes.Note
  alias App.Repo

  @topic "notes"

  def latest do
    Repo.all(from n in Note, order_by: [desc: n.id], limit: 20)
  end

  def add(attrs) do
    with {:ok, note} <- %Note{} |> Note.changeset(attrs) |> Repo.insert() do
      Phoenix.PubSub.broadcast(App.PubSub, @topic, :notes_changed)
      {:ok, note}
    end
  end

  @doc """
  Sends the message `:notes_changed` to the process when a note was added.
  """
  def subscribe do
    Phoenix.PubSub.subscribe(App.PubSub, @topic)
  end
end
