
# Settings of this installation from the file .env (NAME=value per line), written by Cosyses
env_file = File.expand_path("../.env", __dir__)
if File.file?(env_file)
  File.foreach(env_file, chomp: true) do |line|
    name, separator, value = line.partition("=")
    ENV[name.strip] ||= value unless separator.empty? || name.start_with?("#")
  end
end
