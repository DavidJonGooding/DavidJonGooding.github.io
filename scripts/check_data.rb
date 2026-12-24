#!/usr/bin/env ruby
require_relative "newsletter"

begin
  data = {}
  Dir[Newsletter::ROOT.join("_data/*.yml").to_s].sort.each do |path|
    data[File.basename(path, ".yml")] = Newsletter.read(path)
  end
  Newsletter.validate!(data.fetch("orbital_notes"))
  publications = data.fetch("publications")
  keys = publications.map { |group| Newsletter.require_text(group["key"], "publication group key") }
  raise ArgumentError, "publication group keys must be unique and URL-safe" unless keys.uniq == keys && keys.all? { |key| key.match?(/\A[a-z0-9]+(?:-[a-z0-9]+)*\z/) }
  publications.each do |group|
    Newsletter.require_text(group["group"], "publication group name")
    group.fetch("items").each do |item|
      Newsletter.require_text(item["title"], "publication title")
      Newsletter.require_text(item["venue"], "publication venue")
      raise ArgumentError, "publication year missing" unless item["year"].is_a?(Integer)
    end
  end
  projects = data.fetch("projects")
  raise ArgumentError, "project ids must be unique" unless projects.map { |project| project["id"] }.uniq.length == projects.length
  projects.each do |project|
    %w[id title organisation summary].each { |key| Newsletter.require_text(project[key], "project #{key}") }
    raise ArgumentError, "unknown publication group for #{project['title']}" unless keys.include?(project["research"])
    if project["image"]
      raise ArgumentError, "project image missing: #{project['image']}" unless Newsletter.image_present?(project["image"])
      Newsletter.require_text(project["image_alt"], "project image alt")
      %w[width height].each { |key| raise ArgumentError, "invalid project image #{key}" unless project[key].is_a?(Integer) && project[key] > 0 }
    end
  end
  data.fetch("gallery").each do |image|
    raise ArgumentError, "gallery image missing: #{image['src']}" unless Newsletter.image_present?(image["src"])
    Newsletter.require_text(image["caption"], "gallery caption")
    %w[width height].each { |key| raise ArgumentError, "invalid gallery image #{key}" unless image[key].is_a?(Integer) && image[key] > 0 }
  end
  book = data.fetch("book")
  raise ArgumentError, "book.enabled must be true or false" unless [true, false].include?(book["enabled"])
  if book["enabled"]
    Newsletter.require_text(book["title"], "book title")
    Newsletter.require_text(book["description"], "book description")
  end
  puts "Validated #{data.length} data files, #{publications.sum { |group| group.fetch('items').length }} publication records and #{projects.length} selected projects."
rescue ArgumentError, KeyError, Psych::Exception => e
  warn "Data validation failed: #{e.message}"
  exit 1
end
