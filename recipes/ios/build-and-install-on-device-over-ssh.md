1. In the same SSH session, before signing, unlock the login keychain with `security unlock-keychain`, reading the password from a protected file without putting it on a command line or printing it; a locked keychain refuses signing without a GUI.
2. When signing fails with the error that signing requires a development team, `DEVELOPMENT_TEAM` is unset: find the team id in the signing certificate's organizational unit starting from `security find-identity -v -p codesigning`.
3. Build with `xcodebuild` using destination `generic/platform=iOS`, `-allowProvisioningUpdates`, `DEVELOPMENT_TEAM` and `CODE_SIGN_STYLE=Automatic`.
4. Confirm the phone is available with `xcrun devicectl list devices`, then install with `xcrun devicectl device install app` passing the device id, built app path and `--timeout 60`.
5. If the phone is listed as unavailable, the install fails while the build is fine; retry later.
6. Xcode's own sign-in cannot be done over SSH; the signing identity already in the keychain suffices.
