# frozen_string_literal: true

# Needs the database of the tests: HANAMI_ENV=test bundle exec hanami db migrate --no-dump
RSpec.describe "Notes", type: :request, db: true do
  it "adds a note" do
    post "/notes", text: "First <note>"
    expect(last_response.status).to eq 303
    get "/"
    expect(last_response.body).to include "First &lt;note&gt;"
  end

  it "refuses an empty note" do
    post "/notes", text: " "
    expect(last_response.status).to eq 422
  end

  it "refuses other sites" do
    post "/notes", { text: "Note" }, "HTTP_ORIGIN" => "http://evil.example"
    expect(last_response.status).to eq 403
  end
end
