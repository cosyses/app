# Run with: bundle exec ruby test/api_test.rb
require_relative "app_test"

class ApiTest < Minitest::Test
  include Rack::Test::Methods

  def app
    App
  end

  def test_adds_a_note
    post "/api/notes", JSON.generate(text: " From the API "), "CONTENT_TYPE" => "application/json"
    assert_equal 201, last_response.status
    get "/api/notes"
    assert_equal 200, last_response.status
    assert_equal "From the API", JSON.parse(last_response.body).first["text"]
  end

  def test_refuses_an_empty_note
    post "/api/notes", JSON.generate(text: ""), "CONTENT_TYPE" => "application/json"
    assert_equal 422, last_response.status
    assert_equal({ "error" => "A note has 1 to 200 characters." }, JSON.parse(last_response.body))
  end
end
