Feature: iOS device build and install over SSH recipe
  This feature verifies recipes/ios/build-and-install-on-device-over-ssh.md, iOS stack detection
  and routing in the built kogen-canon rules command, INDEX.tsv metadata and README.md documentation.

  Scenario: Recipe documents unattended iOS device build and install over SSH
    Then build-and-install-ios-app-on-device-over-ssh: "recipes/ios/build-and-install-on-device-over-ssh.md" exists and contains the required commands and build flags
    And build-and-install-ios-app-on-device-over-ssh: "recipes/ios/build-and-install-on-device-over-ssh.md" documents keychain unlocking, team resolution, device install and SSH limits without secrets

  Scenario: kogen-canon rules detects iOS repositories and routes the recipe in build only
    Given build-and-install-ios-app-on-device-over-ssh: a task file about installing the app on a phone over SSH
    When build-and-install-ios-app-on-device-over-ssh: I run kogen-canon rules on iOS and non-iOS fixtures with that task file
    Then build-and-install-ios-app-on-device-over-ssh: a project.yml fixture with targets prints "Recipe build-and-install-on-device-over-ssh:" in build and no "Recipe " line in review
    And build-and-install-ios-app-on-device-over-ssh: a project.pbxproj fixture prints "Recipe build-and-install-on-device-over-ssh:" in build
    And build-and-install-ios-app-on-device-over-ssh: a project.yml fixture without targets produces empty output in build
    And build-and-install-ios-app-on-device-over-ssh: a go.mod fixture does not print "Recipe build-and-install-on-device-over-ssh"
    And build-and-install-ios-app-on-device-over-ssh: a project.yml fixture with targets and an unrelated task omits "Recipe build-and-install-on-device-over-ssh"

  Scenario: INDEX.tsv and README.md register the iOS recipe and route
    Then build-and-install-ios-app-on-device-over-ssh: INDEX.tsv has a row for "recipes/ios/build-and-install-on-device-over-ssh.md" with stack "ios", globs "project.yml,*.xcodeproj/**", kind "recipes", exact file byte size and keywords including "device", "install", "devicectl", "ssh", "signing" and "development team"
    And build-and-install-ios-app-on-device-over-ssh: README.md lists the iOS route with project.yml targets and project.pbxproj
