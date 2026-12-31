defmodule AppWeb.PageControllerTest do
  use AppWeb.ConnCase

  test "shows that there are no notes", %{conn: conn} do
    assert conn |> get(~p"/") |> html_response(200) =~ "No notes yet."
  end

  test "adds a note and escapes it", %{conn: conn} do
    conn = post(conn, ~p"/notes", %{"text" => "First <note>"})
    assert redirected_to(conn, 303) == ~p"/"

    assert conn |> get(~p"/") |> html_response(200) =~ "First &lt;note&gt;"
  end

  test "refuses empty and long notes", %{conn: conn} do
    assert conn |> post(~p"/notes", %{"text" => " "}) |> response(422)
    assert conn |> post(~p"/notes", %{"text" => String.duplicate("a", 201)}) |> response(422)
  end

  test "refuses a form without token", %{conn: conn} do
    assert_error_sent 403, fn ->
      conn
      |> put_private(:plug_skip_csrf_protection, false)
      |> post(~p"/notes", %{"text" => "Note"})
    end
  end
end
