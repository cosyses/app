require "test_helper"

class NotesControllerTest < ActionDispatch::IntegrationTest
  test "shows notes" do
    Note.create!(text: "First <note>")
    get root_url
    assert_response :success
    assert_includes response.body, "First &lt;note&gt;"
  end

  test "adds a note" do
    assert_difference("Note.count") do
      post notes_url, params: { note: { text: "New note" } }
    end
    assert_redirected_to root_url
  end

  test "refuses an empty note" do
    assert_no_difference("Note.count") do
      post notes_url, params: { note: { text: "" } }
    end
    assert_response :unprocessable_content
  end
end
