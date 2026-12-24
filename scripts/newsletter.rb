#!/usr/bin/env ruby
# Add a published newsletter edition or validate the shared metadata. Standard library only.
require "date"
require "optparse"
require "uri"
require "yaml"
require "pathname"

module Newsletter
  ROOT = Pathname.new(__dir__).parent
  DATA = ROOT.join("_data/orbital_notes.yml")

  def self.require_text(value, label)
    raise ArgumentError, "#{label} must be a non-empty string" unless value.is_a?(String) && !value.strip.empty?
    value
  end

  def self.iso_date(value)
    require_text(value, "date")
    date = Date.iso8601(value)
    raise ArgumentError, "date must be YYYY-MM-DD" unless value == date.strftime("%Y-%m-%d")
    value
  rescue ArgumentError
    raise ArgumentError, "date must be YYYY-MM-DD"
  end

  def self.linkedin_url(value, prefix)
    require_text(value, "LinkedIn URL")
    uri = URI.parse(value)
    valid = uri.scheme == "https" && %w[linkedin.com www.linkedin.com].include?(uri.host&.downcase) &&
      uri.port == 443 && uri.userinfo.nil? && uri.path.start_with?(prefix) && uri.path.length > prefix.length
    raise ArgumentError, "expected a public LinkedIn #{prefix} URL" unless valid
    "https://www.linkedin.com#{uri.path.sub(%r{/+\z}, "")}/"
  rescue URI::InvalidURIError
    raise ArgumentError, "invalid LinkedIn URL"
  end

  def self.slug(title)
    title.downcase.gsub(/[^a-z0-9]+/, "-").sub(/\A-/, "").sub(/-\z/, "")
  end

  def self.read(path = DATA)
    YAML.safe_load(File.read(path), permitted_classes: [Date], aliases: false)
  end

  def self.image_present?(path)
    return false unless path.is_a?(String) && path.start_with?("/images/")
    relative = Pathname.new(path.delete_prefix("/")).cleanpath
    relative.to_s.start_with?("images/") && ROOT.join(relative).file?
  end

  def self.validate!(data)
    raise ArgumentError, "newsletter metadata must be a mapping" unless data.is_a?(Hash)
    linkedin_url(data["url"], "/newsletters/")
    require_text(data["description"], "newsletter description")
    raise ArgumentError, "editions must be a list" unless data["editions"].is_a?(Array)
    ids = []
    urls = []
    data["editions"].each do |edition|
      raise ArgumentError, "edition must be a mapping" unless edition.is_a?(Hash)
      id = require_text(edition["id"], "edition id")
      raise ArgumentError, "invalid edition id: #{id}" unless id.match?(/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/)
      raise ArgumentError, "duplicate edition id: #{id}" if ids.include?(id)
      ids << id
      require_text(edition["title"], "#{id} title")
      require_text(edition["description"], "#{id} description")
      iso_date(edition["date"])
      url = linkedin_url(edition["url"], "/pulse/")
      raise ArgumentError, "use a canonical article URL without tracking parameters: #{url}" unless edition["url"] == url
      raise ArgumentError, "duplicate LinkedIn article URL: #{url}" if urls.include?(url)
      urls << url
      if edition.key?("image")
        raise ArgumentError, "#{id}: image must be an existing file under /images/" unless image_present?(edition["image"])
        require_text(edition["image_alt"], "#{id} image alt text")
        %w[image_width image_height].each do |key|
          raise ArgumentError, "#{id}: #{key} must be a positive integer" unless edition[key].is_a?(Integer) && edition[key] > 0
        end
      elsif %w[image_alt image_width image_height].any? { |key| edition.key?(key) }
        raise ArgumentError, "#{id}: image details supplied without an image"
      end
    end
    true
  end

  def self.add!(data, options)
    title = require_text(options["title"], "title").strip
    edition = {
      "id" => options["id"] || slug(title),
      "title" => title,
      "date" => iso_date(options["date"]),
      "description" => require_text(options["description"], "description").strip,
      "url" => linkedin_url(options["url"], "/pulse/")
    }
    %w[image image_alt image_width image_height].each { |key| edition[key] = options[key] if options.key?(key) }
    data["editions"] << edition
    validate!(data)
    data["editions"].sort_by! { |entry| [entry["date"], entry["id"]] }
    data["editions"].reverse!
    edition
  end

  def self.run(args)
    command = args.shift
    if command == "check"
      abort "Usage: ruby scripts/newsletter.rb check" unless args.empty?
      data = read
      validate!(data)
      puts "Validated #{data['editions'].length} Orbital Notes edition(s)."
      return
    end

    opts = {}
    dry_run = false
    parser = OptionParser.new do |p|
      p.banner = "Usage: ruby scripts/newsletter.rb add --title TITLE --date YYYY-MM-DD --description SUMMARY --url LINK [options]"
      p.on("--title TITLE") { |v| opts["title"] = v }
      p.on("--date DATE") { |v| opts["date"] = v }
      p.on("--description SUMMARY") { |v| opts["description"] = v }
      p.on("--url LINK") { |v| opts["url"] = v }
      p.on("--id ID", "Optional stable URL-safe identifier") { |v| opts["id"] = v }
      p.on("--image PATH") { |v| opts["image"] = v }
      p.on("--image-alt TEXT") { |v| opts["image_alt"] = v }
      p.on("--image-width WIDTH", Integer) { |v| opts["image_width"] = v }
      p.on("--image-height HEIGHT", Integer) { |v| opts["image_height"] = v }
      p.on("--dry-run", "Validate and print the updated YAML without saving") { dry_run = true }
      p.on("-h", "--help") { puts p; return }
    end
    if command.nil? || %w[-h --help].include?(command)
      puts "Commands: check, add\n#{parser}"
      return
    end
    abort "Unknown command #{command.inspect}. Use check or add --help." unless command == "add"
    parser.parse!(args)
    abort "Unexpected options: #{args.join(' ')}" unless args.empty?
    data = read
    validate!(data)
    entry = add!(data, opts)
    output = YAML.dump(data)
    if dry_run
      puts output
    else
      # Atomic replacement after validation; a failed run leaves the source unchanged.
      temporary = Pathname.new("#{DATA}.tmp")
      begin
        temporary.write(output)
        temporary.rename(DATA)
      ensure
        temporary.delete if temporary.exist?
      end
      puts "Added #{entry['title']}. Review the diff and open a pull request with the metadata change."
    end
  end
end

if $PROGRAM_NAME == __FILE__
  begin
    Newsletter.run(ARGV)
  rescue ArgumentError, OptionParser::ParseError, Psych::Exception => e
    warn "Error: #{e.message}"
    exit 1
  end
end
