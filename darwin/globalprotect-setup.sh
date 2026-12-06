# shellcheck shell=bash

set -euo pipefail

# A failed VPN setup should still let the rest of system activation finish.
trap 'echo "GlobalProtect setup failed. See the installer or preference error above." >&2; exit 0' ERR

portal=vpn.gatech.edu
installer_url="https://$portal/global-protect/getmsi.esp?platform=mac&version=none"
# Georgia Tech serves the current installer at this URL. This pin is for 6.2.8-243.
# Verify the replacement package and update the hash when it changes.
installer_sha256=5196b36ec69348f21bc8b3d1bbc4034f09d21a8fecc49e931a2e0db4b03421a3
preferences=/Library/Preferences/com.paloaltonetworks.GlobalProtect.settings.plist
portal_entry=':Palo Alto Networks:GlobalProtect:PanSetup:Portal'

# Set the portal before the installer launches the client.
if [[ "$(/usr/libexec/PlistBuddy -c "Print '$portal_entry'" "$preferences" 2>/dev/null)" != "$portal" ]]; then
  /usr/libexec/PlistBuddy -c "Set '$portal_entry' $portal" "$preferences" >/dev/null 2>&1 ||
    /usr/libexec/PlistBuddy -c "Add '$portal_entry' string $portal" "$preferences"
fi

if [[ -x /Applications/GlobalProtect.app/Contents/MacOS/GlobalProtect ]] &&
  /usr/sbin/pkgutil --pkg-info com.paloaltonetworks.globalprotect.pkg >/dev/null 2>&1; then
  exit 0
fi

echo "Installing GlobalProtect from Georgia Tech..." >&2
package="$(
  nix store prefetch-file --json --name GlobalProtect.pkg --expected-hash "$installer_sha256" \
    --option connect-timeout 10 --option download-attempts 1 --option stalled-download-timeout 30 \
    "$installer_url" | /usr/bin/plutil -extract storePath raw -o - -
)"
/usr/sbin/installer -pkg "$package" -target /
