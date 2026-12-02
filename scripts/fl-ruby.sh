#!/bin/bash
# Runs a Ruby script with Homebrew fastlane's gems (spaceship), as /opt/homebrew/bin/fastlane sets them up,
# for fastlane/readback.rb, custom_product_pages.rb and dedupe_screenshots.rb.
# /opt/homebrew/opt/fastlane follows Homebrew's current fastlane, so an upgrade needs no edit here.
FL=/opt/homebrew/opt/fastlane/libexec
PATH="/opt/homebrew/opt/ruby/bin:$FL/bin:$PATH" GEM_PATH="$FL" exec /opt/homebrew/opt/ruby/bin/ruby "$@"
