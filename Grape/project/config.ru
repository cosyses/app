require "grape"

if ENV["RACK_ENV"] == "development"
  # Loads changed files again. A file has the class of its name, e.g. note_list.rb the class NoteList
  require "rack/unreloader"
  unreloader = Rack::Unreloader.new(handle_reload_errors: true) { App }
  files = Dir["*.rb"].sort - ["app.rb"]
  [*files, "app.rb"].each do |file|
    unreloader.require(file) { |path| File.basename(path, ".rb").split("_").map(&:capitalize).join }
  end
  files.each { |file| unreloader.record_dependency(file, "app.rb") }
  run unreloader
else
  require_relative "app"
  App.compile!
  run App
end
