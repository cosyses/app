defmodule AppWeb.NotesLiveTest do
  use AppWeb.ConnCase

  import Phoenix.LiveViewTest

  test "shows a new note in all open pages", %{conn: conn} do
    {:ok, first, _html} = live(conn, ~p"/")
    {:ok, second, _html} = live(conn, ~p"/")

    first |> element("form") |> render_submit(%{"text" => "First <note>"})

    assert render(first) =~ "First &lt;note&gt;"
    assert render(second) =~ "First &lt;note&gt;"
  end

  test "refuses an empty note", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert view |> element("form") |> render_submit(%{"text" => " "}) =~
             "A note has 1 to 200 characters"
  end
end
