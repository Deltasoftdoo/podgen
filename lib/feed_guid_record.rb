# frozen_string_literal: true

require_relative "atomic_writer"
require_relative "yaml_loader"

# Every guid a podcast's feeds have ever carried (P29-3): a union-only
# list in output/<podcast>/feed_guids.yml, next to the feeds. A feed drops
# a scrapped or moved episode at its next regeneration; this record does
# not, so the day slot of a guid subscribers may hold is never handed out
# again (PodcastConfig#episode_basename reads it beside the feeds on disk).
# RssGenerator adds the guids of the feed it replaces and of the feed it
# writes, so the first regeneration seeds the record from the feed on disk.
module FeedGuidRecord
  FILE = "feed_guids.yml"
  GUID = %r{<guid\b[^>]*>\s*([^<]*?)\s*</guid>}

  module_function

  def path(dir) = File.join(dir, FILE)

  # Guid texts of a feed file; a plain text scan, so a feed REXML would
  # reject still counts. [] when the file is missing.
  def guids_in(feed_path)
    File.file?(feed_path) ? File.read(feed_path).scan(GUID).flatten : []
  end

  # A record that cannot be read, or exists but is empty (add never
  # writes an empty one), raises: reading it as empty would free every
  # slot it protects.
  def read(dir)
    YamlLoader.load(path(dir), default: [], raise_on_error: true, empty: :raise)
  end

  # Adds +guids+ to the record; never removes one. Written only on change.
  def add(dir, guids)
    current = read(dir)
    merged = (current | guids.map(&:to_s).reject(&:empty?)).sort
    AtomicWriter.write_yaml(path(dir), merged) unless merged == current
    merged
  end
end
