defmodule AppWeb.NoteController do
  use AppWeb, :controller

  def create(conn, params) do
    case App.Notes.add(params["text"]) do
      {:ok, _note} ->
        conn |> put_status(:see_other) |> redirect(to: ~p"/")

      {:error, %Ash.Error.Invalid{}} ->
        conn |> put_status(422) |> text("A note has 1 to 200 characters")
    end
  end
end
