{ pkgs, ... }:
let
  portal = "vpn.gatech.edu";
  installerUrl = "https://${portal}/global-protect/getmsi.esp?platform=mac&version=none";
  # Georgia Tech serves the current installer at this URL. This pin is for 6.2.8-243.
  # Verify the replacement package and update the hash when it changes.
  installerSha256 = "5196b36ec69348f21bc8b3d1bbc4034f09d21a8fecc49e931a2e0db4b03421a3";
  setup = pkgs.writeShellScript "setup-globalprotect" ''
    set -eu

    preferences=/Library/Preferences/com.paloaltonetworks.GlobalProtect.settings.plist
    portalEntry=':Palo Alto Networks:GlobalProtect:PanSetup:Portal'

    # The installer starts GlobalProtect, so set the portal before installing.
    # Preserve the rest of the plist, which also holds settings managed by the app.
    if [ "$(/usr/libexec/PlistBuddy -c "Print '$portalEntry'" "$preferences" 2>/dev/null)" != "${portal}" ]; then
      /usr/libexec/PlistBuddy -c "Set '$portalEntry' ${portal}" "$preferences" >/dev/null 2>&1 ||
        /usr/libexec/PlistBuddy -c "Add '$portalEntry' string ${portal}" "$preferences"
    fi

    if [ ! -x /Applications/GlobalProtect.app/Contents/MacOS/GlobalProtect ] ||
      ! /usr/sbin/pkgutil --pkg-info com.paloaltonetworks.globalprotect.pkg >/dev/null 2>&1; then
      packageDir="$(/usr/bin/mktemp -d /private/tmp/globalprotect.XXXXXXXX)"
      trap '/bin/rm -rf -- "$packageDir"' EXIT
      package="$packageDir/GlobalProtect.pkg"

      echo "Installing GlobalProtect from Georgia Tech..." >&2
      /usr/bin/curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
        --connect-timeout 10 --max-time 180 --output "$package" "${installerUrl}"
      printf '%s  %s\n' "${installerSha256}" "$package" | /usr/bin/shasum -a 256 -c -
      /usr/sbin/installer -pkg "$package" -target /
    fi
  '';
in
{
  system.activationScripts.postActivation.text = ''
    if ! ${setup}; then
      echo "GlobalProtect setup failed. See the installer or preference error above." >&2
    fi
  '';
}
