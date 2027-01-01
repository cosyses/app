# Run with: bundle exec ruby test/app_test.rb
ENV["APP_ENV"] = ENV["RACK_ENV"] = "test"
ENV["APP_HOSTS"] = "example.org"

require "tmpdir"

# A database of its own, not that of .env
directory = Dir.mktmpdir
ENV["DATABASE_URL"] = "sqlite://#{directory}/test.db"

require "minitest/autorun"
require "rack/test"
require_relative "../app"

Minitest.after_run { FileUtils.remove_entry(directory) }

class AppTest < Minitest::Test
  include Rack::Test::Methods

  def app
    App
  end

  def test_adds_a_note
    post "/notes", text: "First <note>"
    assert_equal 303, last_response.status
    get "/"
    assert_includes last_response.body, "First &lt;note&gt;"
  end

  def test_refuses_an_empty_note
    post "/notes", text: " "
    assert_equal 422, last_response.status
  end

  def test_refuses_other_sites
    post "/notes", { text: "Note" }, "HTTP_ORIGIN" => "http://evil.example"
    assert_equal 403, last_response.status
  end

  def test_refuses_other_hosts
    get "/", {}, "HTTP_HOST" => "evil.example"
    assert_equal 403, last_response.status
  end
end
