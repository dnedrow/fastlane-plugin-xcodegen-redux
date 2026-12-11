# Spec Delta

## Purpose

Defines how the plugin's actions find the XcodeGen binary, install it through Homebrew when it is missing, and enforce a minimum version, so that lanes behave predictably on developer machines and CI.

## ADDED Requirements

### Requirement: Custom executable is used as given
When the `executable` option is provided, the actions SHALL run that executable and SHALL NOT search the `PATH` or attempt to install XcodeGen.

#### Scenario: Custom executable
- **WHEN** a lane calls `xcodegen(executable: "./bin/xcodegen", quiet: true)`
- **THEN** `./bin/xcodegen` is run with `--quiet`, and no lookup or Homebrew command is run

### Requirement: Default executable comes from the PATH
When `executable` is not provided, the actions SHALL use the `xcodegen` binary found on the `PATH`.

#### Scenario: XcodeGen already installed
- **WHEN** `xcodegen` is on the `PATH` and a lane calls `xcodegen`
- **THEN** that binary is run and no Homebrew command is run

### Requirement: Automatic installation through Homebrew
When `executable` is not provided, `xcodegen` is not on the `PATH`, and the `install` option is true, the actions SHALL install XcodeGen by running `brew install xcodegen` and then continue. The `install` option SHALL default to true. Installation SHALL NOT add a Homebrew tap.

#### Scenario: Missing binary with default options
- **WHEN** `xcodegen` is not on the `PATH` and a lane calls `xcodegen`
- **THEN** `brew install xcodegen` is run, followed by the requested XcodeGen command

#### Scenario: Homebrew is not available
- **WHEN** `xcodegen` is not on the `PATH`, `install` is true, and `brew` is not on the `PATH`
- **THEN** the lane fails with an error explaining that XcodeGen is missing and Homebrew is unavailable to install it

#### Scenario: Installation fails
- **WHEN** `brew install xcodegen` exits with a non-zero status
- **THEN** the lane fails and the XcodeGen command is not run

### Requirement: Installation can be disabled
When `install` is false and `xcodegen` cannot be found, the actions SHALL fail with an error that says XcodeGen was not found and names the `executable` and `install` options as remedies, without running Homebrew.

#### Scenario: Missing binary with install disabled
- **WHEN** `xcodegen` is not on the `PATH` and a lane calls `xcodegen(install: false)`
- **THEN** the lane fails with the not-found error and no Homebrew command is run

#### Scenario: Install disabled through the environment
- **WHEN** `XCODEGEN_INSTALL` is set to `false` and `xcodegen` is not on the `PATH`
- **THEN** the lane fails with the not-found error

### Requirement: Minimum version check
When `minimum_version` is provided, the actions SHALL determine the version of the resolved XcodeGen binary and SHALL proceed only if it is greater than or equal to `minimum_version`, compared as version numbers. When `minimum_version` is omitted, no version check SHALL be performed.

#### Scenario: Version is sufficient
- **WHEN** the binary reports version 2.49.0 and a lane calls `xcodegen(minimum_version: "2.40.0")`
- **THEN** the XcodeGen command is run

#### Scenario: Numeric comparison
- **WHEN** the binary reports version 2.9.0 and `minimum_version` is "2.10.0"
- **THEN** the version is treated as too old

#### Scenario: Version cannot be determined
- **WHEN** `minimum_version` is set and the binary's version output cannot be parsed
- **THEN** the lane fails with an error stating that the XcodeGen version could not be determined

#### Scenario: Malformed minimum version
- **WHEN** a lane calls `xcodegen(minimum_version: "latest")`
- **THEN** the lane fails with an error identifying the `minimum_version` option

### Requirement: Upgrade when the version is too old
When the version is below `minimum_version`, `executable` is not provided, `install` is true, and Homebrew reports XcodeGen as an installed formula, the actions SHALL run `brew upgrade xcodegen` and check the version again. In every other case, or if the version is still too old after upgrading, the lane SHALL fail with an error stating the found and required versions.

#### Scenario: Homebrew-managed binary is upgraded
- **WHEN** the Homebrew-installed binary reports 2.30.0, `minimum_version` is "2.40.0", and the upgrade brings it to 2.49.0
- **THEN** `brew upgrade xcodegen` is run and then the XcodeGen command is run

#### Scenario: Still too old after upgrade
- **WHEN** the version remains below `minimum_version` after `brew upgrade xcodegen`
- **THEN** the lane fails with an error stating the found and required versions

#### Scenario: Custom executable too old
- **WHEN** `executable` is provided and its version is below `minimum_version`
- **THEN** the lane fails with the version error and no Homebrew command is run

#### Scenario: Install disabled and too old
- **WHEN** `install` is false and the version is below `minimum_version`
- **THEN** the lane fails with the version error and no Homebrew command is run

#### Scenario: Not managed by Homebrew
- **WHEN** the binary on the `PATH` is too old and Homebrew does not report XcodeGen as an installed formula
- **THEN** the lane fails with the version error and no upgrade is attempted

### Requirement: No additional fastlane plugins required
The actions SHALL work with only fastlane and this gem installed; installing or upgrading XcodeGen SHALL NOT depend on any other fastlane plugin.

#### Scenario: Fresh Pluginfile
- **WHEN** a project's Pluginfile lists only `fastlane-plugin-xcodegen_redux`
- **THEN** both actions load and the automatic installation path is available
