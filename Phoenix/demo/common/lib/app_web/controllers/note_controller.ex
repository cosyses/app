defmodule AppWeb.NoteController do
  use AppWeb, :controller

  alias App.Notes

  def create(conn, params) do
    case Notes.add(Map.take(params, ["text"])) do
      {:ok, _note} ->
        conn |> put_status(:see_other) |> redirect(to: ~p"/")

      {:error, _changeset} ->
        conn |> put_status(422) |> text("A note has 1 to 200 characters")
    end
  end
end
