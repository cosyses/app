# frozen_string_literal: true

require "test_helper"

# Needs the database of the tests: HANAMI_ENV=test bundle exec hanami db migrate --no-dump
class NotesTest < RequestTest
  include TestSupport::DB

  test "adds a note" do
    post "/notes", text: "First <note>"
    assert_equal 303, last_response.status
    get "/"
    assert_includes last_response.body, "First &lt;note&gt;"
  end

  test "refuses an empty note" do
    post "/notes", text: " "
    assert_equal 422, last_response.status
  end

  test "refuses other sites" do
    post "/notes", { text: "Note" }, "HTTP_ORIGIN" => "http://evil.example"
    assert_equal 403, last_response.status
  end
end
