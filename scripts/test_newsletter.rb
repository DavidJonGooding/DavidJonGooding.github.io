#!/usr/bin/env ruby
require_relative "newsletter"
require "minitest/autorun"

class NewsletterTest < Minitest::Test
  def setup
    @data = {"url" => "https://www.linkedin.com/newsletters/orbital-notes-123/", "description" => "Research reviews.", "editions" => []}
    @options = {"title" => "New edition", "date" => "2026-12-21", "description" => "An article.", "url" => "https://www.linkedin.com/pulse/new-edition-abc/?trackingId=123"}
  end

  def test_add_normalises_tracking_url_and_sorts
    entry = Newsletter.add!(@data, @options)
    assert_equal "new-edition", entry["id"]
    assert_equal "https://www.linkedin.com/pulse/new-edition-abc/", entry["url"]
    Newsletter.add!(@data, @options.merge("title" => "Newer article", "url" => "https://www.linkedin.com/pulse/newer-article/", "date" => "2026-12-22"))
    assert_equal "newer-article", @data["editions"].first["id"]
  end

  def test_duplicate_article_rejected
    Newsletter.add!(@data, @options)
    assert_raises(ArgumentError) { Newsletter.add!(@data, @options.merge("title" => "Different name")) }
  end

  def test_bad_url_and_invalid_date_rejected
    assert_raises(ArgumentError) { Newsletter.add!(@data, @options.merge("url" => "https://example.com/pulse/new-edition/")) }
    assert_raises(ArgumentError) { Newsletter.add!(@data, @options.merge("date" => "2026-02-30")) }
  end

  def test_noncanonical_manual_url_rejected
    @data["editions"] = [@options.merge("id" => "new-edition")]
    assert_raises(ArgumentError) { Newsletter.validate!(@data) }
  end
end
