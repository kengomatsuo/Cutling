# dedupe_screenshots.rb — removes the second copy of a store frame that deliver uploaded twice.
#
# Usage: scripts/fl-ruby.sh fastlane/dedupe_screenshots.rb [IOS|MAC_OS] [locale ...] [--apply]
#
# deliver retries an upload that had already landed, so a set can hold one frame twice; both copies
# carry the same checksum and file name, so the copy is found by checksum and deleted by its id.
# The first copy in the set's order is kept. Each set's order is then compared with the frames on
# disk (fastlane/frames/<locale>/<device>-*.png, sorted), which is what the upload lanes send.
# Without --apply it only prints what it would delete.

require 'spaceship'
require 'json'
require 'digest'

cfg = JSON.parse(File.read(File.join(__dir__, "asc_api_key.json")))
Spaceship::ConnectAPI.auth(key_id: cfg["key_id"], issuer_id: cfg["issuer_id"], key: cfg["key"])
app = Spaceship::ConnectAPI::App.find("com.matsuokengo.Cutling")

platform = ARGV.find { |a| %w[IOS MAC_OS].include?(a) } || "IOS"
locales = ARGV.reject { |a| a.start_with?("--") || %w[IOS MAC_OS].include?(a) }
apply = ARGV.include?("--apply")
DEVICE = { "APP_IPHONE_67" => "iphone", "APP_IPAD_PRO_3GEN_129" => "ipad", "APP_IPHONE_DUO" => "duo", "APP_DESKTOP" => "mac" }

version = app.get_edit_app_store_version(platform: platform) or abort("no editable #{platform} version")
puts "#{platform} #{version.version_string} (#{version.app_store_state})#{apply ? '' : ', dry run'}"
version.get_app_store_version_localizations.sort_by(&:locale).each do |l|
  next unless locales.empty? || locales.include?(l.locale)
  l.get_app_screenshot_sets.each do |s|
    type = s.screenshot_display_type
    seen = {}
    kept = []
    s.app_screenshots.to_a.each_with_index do |shot, i|
      sum = shot.source_file_checksum
      if seen.key?(sum)
        puts "#{l.locale} #{type} position #{i + 1} #{shot.id} repeats position #{seen[sum] + 1}#{apply ? ', deleted' : ''}"
        shot.delete! if apply
      else
        seen[sum] = i
        kept << sum
      end
    end
    next unless (dev = DEVICE[type])
    disk = Dir.glob(File.join(__dir__, "frames", l.locale, "#{dev}-*.png")).sort.map { |f| Digest::MD5.file(f).hexdigest }
    puts "#{l.locale} #{type} #{kept == disk ? 'matches disk in order' : "differs from disk (#{kept.size} kept, #{disk.size} on disk)"}" if seen.size < s.app_screenshots.to_a.size || kept != disk
  end
end
