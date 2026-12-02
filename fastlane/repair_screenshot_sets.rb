# repair_screenshot_sets.rb — makes an editable version's screenshot sets hold exactly the frames on disk, in order.
#
# Usage: scripts/fl-ruby.sh fastlane/repair_screenshot_sets.rb [IOS|MAC_OS] [locale ...] [--apply]
#
# Disk is fastlane/frames/<locale>/<device>-*.png, sorted: what the upload lanes send. deliver retries an upload
# that had already landed, so a set can hold one frame twice under one file name; that second copy is found by
# checksum and deleted by its id. App Store Connect can also list one screenshot twice in a set, with one id:
# that is one record, never a copy, so a set is read unique by id before anything is deleted. A screenshot not on
# disk is deleted, a frame missing from the set is uploaded, and the set is then put in disk order. Of two records
# sharing a checksum the one in state COMPLETE is kept: on 2026-12-02 the other was a leftover that vanished once
# the finished copy was deleted, leaving the frame missing.
# Without --apply it only prints what it would do; sets already matching disk print nothing.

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
    next unless (dev = DEVICE[type])
    tag = "#{l.locale} #{type}"
    files = Dir.glob(File.join(__dir__, "frames", l.locale, "#{dev}-*.png")).sort
    disk = files.map { |f| Digest::MD5.file(f).hexdigest }
    next puts("#{tag}: two frames on disk are the same image; left alone") if disk.uniq.size != disk.size

    listed = s.app_screenshots.to_a
    shots = listed.uniq(&:id)
    puts "#{tag}: App Store Connect lists #{listed.size - shots.size} screenshot(s) twice under one id" if shots.size < listed.size
    next if shots.map(&:source_file_checksum) == disk

    # Of two records with one checksum, the one App Store Connect finished taking in is the frame; the other is
    # what a retried upload left behind, and deleting the finished one leaves a frame missing.
    keep, drop = {}, []
    shots.group_by(&:source_file_checksum).each do |sum, xs|
      next drop.concat(xs) unless disk.include?(sum)
      keep[sum] = xs.find(&:complete?) || xs.first
      drop.concat(xs - [keep[sum]])
    end
    drop.each do |x|
      state = (x.asset_delivery_state || {})["state"]
      why = keep.key?(x.source_file_checksum) ? "#{state}, second copy of #{keep[x.source_file_checksum].id}" : "#{state}, not on disk"
      puts "#{tag}: delete #{x.id} (#{x.file_name}, #{why})"
      x.delete! if apply
    end
    files.each_with_index do |f, i|
      next if keep.key?(disk[i])
      puts "#{tag}: upload #{File.basename(f)}"
      keep[disk[i]] = s.upload_screenshot(path: f, wait_for_processing: true) if apply
    end
    next puts("#{tag}: then order as on disk") unless apply

    s.reorder_screenshots(app_screenshot_ids: disk.map { |m| keep[m].id })
    after = Spaceship::ConnectAPI::AppScreenshotSet.get(app_screenshot_set_id: s.id).app_screenshots.to_a.uniq(&:id).map(&:source_file_checksum)
    puts "#{tag}: #{after == disk ? "now #{disk.size} frames matching disk in order" : 'STILL DIFFERS from disk'}"
  end
end
