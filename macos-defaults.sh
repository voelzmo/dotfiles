#!/usr/bin/env bash
# Applies macOS preferences. Safe to re-run, nothing here needs sudo.
#
# Inspired by https://github.com/mathiasbynens/dotfiles/blob/main/.macos, but only the settings
# that are wanted here, checked against what a fresh macOS does by default.
#
# To find the key of a setting: run `defaults read > before.txt`, change it in System Settings,
# run it again into after.txt and diff the two.

set -euo pipefail

echo 'Dock'
# where it lives and that it gets out of the way
defaults write com.apple.dock orientation -string right
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock tilesize -int 64
# show instantly when hovering and keep the animation short
defaults write com.apple.dock autohide-delay -float 0
defaults write com.apple.dock autohide-time-modifier -float 0.15
# less clutter and movement
defaults write com.apple.dock show-recents -bool false
defaults write com.apple.dock minimize-to-application -bool true
defaults write com.apple.dock mineffect -string scale
defaults write com.apple.dock launchanim -bool false

echo 'Desktops (Spaces)'
# keep the desktops in the order they were created, so that Ctrl+N always goes to the same one
defaults write com.apple.dock mru-spaces -bool false
# switching to an app goes to a desktop with its windows. The default, made explicit: apps assigned to a desktop
# rely on it, see README.
defaults write NSGlobalDomain AppleSpacesSwitchOnActivate -bool true
# Ctrl+1-4 switches to desktop 1-4. IDs 118-121 are "Switch to Desktop 1-4" in Keyboard Shortcuts > Mission Control.
# The parameters are what System Settings writes: no character (65535), the key code of 1-4, Control (262144).
# System Settings only lists these shortcuts once that many desktops exist.
desktop_keycodes=(18 19 20 21)
for i in "${!desktop_keycodes[@]}"; do
  defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add "$((118 + i))" \
    "<dict><key>enabled</key><true/><key>value</key><dict><key>parameters</key><array><integer>65535</integer><integer>${desktop_keycodes[i]}</integer><integer>262144</integer></array><key>type</key><string>standard</string></dict></dict>"
done
# applies keyboard shortcuts without logging out
/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u

echo 'Finder'
# files: always show extensions (also avoids being fooled by invoice.pdf.exe) and don't warn when renaming them
defaults write NSGlobalDomain AppleShowAllExtensions -bool true
defaults write com.apple.finder FXEnableExtensionChangeWarning -bool false
# folders first when sorting by name, and search the current folder instead of the whole Mac
defaults write com.apple.finder _FXSortFoldersFirst -bool true
defaults write com.apple.finder FXDefaultSearchScope -string SCcf
# don't litter network shares and USB sticks with .DS_Store files
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true
defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true
# also expand the "Sharing & Permissions" pane in Get Info. Adds to the other expanded panes instead of replacing them.
defaults write com.apple.finder FXInfoPanesExpanded -dict-add Privileges -bool true
# show ~/Library
chflags nohidden ~/Library

echo 'General UI'
# open the save and print dialogs expanded
defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode -bool true
defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode2 -bool true
defaults write NSGlobalDomain PMPrintingExpandedStateForPrint -bool true
defaults write NSGlobalDomain PMPrintingExpandedStateForPrint2 -bool true
# save new documents to disk, not to iCloud
defaults write NSGlobalDomain NSDocumentSaveNewDocumentsToCloud -bool false
# no delay before the file name shows up when hovering over a window title
defaults write NSGlobalDomain NSToolbarTitleViewRolloverDelay -float 0
# quit the printer app once the print jobs are done
defaults write com.apple.print.PrintingPrefs 'Quit When Finished' -bool true

echo 'Screenshots'
# macOS doesn't create the folder and silently falls back to the Desktop when it is missing
mkdir -p "${HOME}/Desktop/Screenshots"
# newer macOS keeps one location per kind and ignores the plain 'location' for screenshots. Found by
# changing it in Cmd-Shift-5 > Options and diffing the preferences. macOS stores it with a literal ~.
# shellcheck disable=SC2088
defaults write com.apple.screencapture location-screenshot -string '~/Desktop/Screenshots'
# screen recordings go to the same folder
# shellcheck disable=SC2088
defaults write com.apple.screencapture location-screenrecording -string '~/Desktop/Screenshots'
# older macOS only knows this one
# shellcheck disable=SC2088
defaults write com.apple.screencapture location -string '~/Desktop/Screenshots'
# no drop shadow around window screenshots
defaults write com.apple.screencapture disable-shadow -bool true

echo 'Activity Monitor'
# show all processes. 100 is what the app writes for View > All Processes, not the 0 older guides use.
# The sort order isn't set here: it isn't a plain key, the app stores it in an opaque binary blob.
defaults write com.apple.ActivityMonitor ShowCategory -int 100

echo 'iTerm'
# load the settings from com.googlecode.iterm2.plist in this repo instead of ~/Library/Preferences.
# iTerm reads this on start, so restart it afterwards. It is not restarted here, this script may run inside it.
defaults write com.googlecode.iterm2 PrefsCustomFolder -string "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
defaults write com.googlecode.iterm2 LoadPrefsFromCustomFolder -bool true

# apps only reread their preferences on start, launchd restarts them right away
killall Dock Finder || true
