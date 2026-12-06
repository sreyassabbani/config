def setup [] {
  let portal = "vpn.gatech.edu"
  let preferences = "/Library/Preferences/com.paloaltonetworks.GlobalProtect.settings.plist"
  let entry = ":Palo Alto Networks:GlobalProtect:PanSetup:Portal"

  # Set the portal before the installer launches the client.
  let saved_portal = (try {
    ^/usr/libexec/PlistBuddy -c $"Print '($entry)'" $preferences err> /dev/null | str trim
  })
  if $saved_portal != $portal {
    try {
      ^/usr/libexec/PlistBuddy -c $"Set '($entry)' ($portal)" $preferences out+err> /dev/null
    } catch {
      ^/usr/libexec/PlistBuddy -c $"Add '($entry)' string ($portal)" $preferences
    }
  }

  let app = "/Applications/GlobalProtect.app/Contents/MacOS/GlobalProtect"
  let receipt = "com.paloaltonetworks.globalprotect.pkg"
  if (^/bin/test -x $app | complete).exit_code == 0 and (^/usr/sbin/pkgutil --pkg-info $receipt | complete).exit_code == 0 {
    return
  }

  # Georgia Tech serves the current installer at this URL. This pin is for 6.2.8-243.
  let url = $"https://($portal)/global-protect/getmsi.esp?platform=mac&version=none"
  let hash = "sha256-UZazbsaTSPIbyLPRu8QDTwnSGo/sxJ6TGi4NtLA0IaM="
  print --stderr "Installing GlobalProtect from Georgia Tech..."
  let package = (
    ^nix store prefetch-file --json --name GlobalProtect.pkg --expected-hash $hash
      --option connect-timeout 10 --option download-attempts 1 --option stalled-download-timeout 30
      $url
    | from json
    | get storePath
  )
  ^/usr/sbin/installer -pkg $package -target /
}

try { setup } catch {|error|
  print --stderr $"GlobalProtect setup failed. ($error.msg)"
}
