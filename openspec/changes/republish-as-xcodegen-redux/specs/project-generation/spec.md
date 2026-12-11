# Spec Delta

## Purpose

Lets a fastlane lane generate an Xcode project from an XcodeGen project spec through the `xcodegen` action, with lane options that map onto the XcodeGen `generate` command.

## ADDED Requirements

### Requirement: Drop-in compatibility with the original plugin
The `xcodegen` action SHALL accept the options `executable`, `spec`, `project`, `quiet`, `use_cache`, `cache_path`, and `project_root`, and SHALL read each from the same `XCODEGEN_*` environment variable as `fastlane-plugin-xcodegen` 1.1.0, with the same meaning.

#### Scenario: Existing Fastfile call
- **WHEN** a lane calls `xcodegen(spec: "project.yml", project: "App", quiet: true, use_cache: true)`
- **THEN** XcodeGen's generate command runs with `--spec`, `--project`, `--quiet`, and `--use-cache`

#### Scenario: Option supplied through the environment
- **WHEN** `XCODEGEN_SPEC` is set and a lane calls `xcodegen` with no arguments
- **THEN** XcodeGen's generate command runs with `--spec` set from that variable

#### Scenario: No options
- **WHEN** a lane calls `xcodegen` with no arguments and no `XCODEGEN_*` variables are set
- **THEN** XcodeGen's generate command runs with no additional flags

### Requirement: Path options are passed as absolute paths
The action SHALL expand the values of `spec`, `project`, `cache_path`, and `project_root` to absolute paths before passing them to XcodeGen, and SHALL pass each value as a single argument regardless of spaces or shell metacharacters.

#### Scenario: Home-relative cache path
- **WHEN** a lane calls `xcodegen(cache_path: "~/.xcodegen/cache/MyProject")`
- **THEN** XcodeGen receives `--cache-path` with the path under the current user's home directory

#### Scenario: Path containing a space
- **WHEN** a lane calls `xcodegen(project: "/tmp/My Project")`
- **THEN** XcodeGen receives `/tmp/My Project` as one argument to `--project`

### Requirement: Boolean flags are only passed when enabled
The action SHALL pass `--quiet`, `--use-cache`, `--no-env`, and `--only-plists` only when the corresponding option (`quiet`, `use_cache`, `no_env`, `only_plists`) is true, and SHALL reject non-boolean values for these options.

#### Scenario: Flags disabled
- **WHEN** a lane calls `xcodegen(quiet: false, use_cache: false)`
- **THEN** XcodeGen runs without `--quiet` and without `--use-cache`

#### Scenario: Environment expansion disabled
- **WHEN** a lane calls `xcodegen(no_env: true)`
- **THEN** XcodeGen runs with `--no-env`

#### Scenario: Plists only
- **WHEN** a lane calls `xcodegen(only_plists: true)`
- **THEN** XcodeGen runs with `--only-plists`

#### Scenario: Non-boolean flag value
- **WHEN** a lane calls `xcodegen(quiet: "sometimes")`
- **THEN** the lane fails with an error identifying the `quiet` option

### Requirement: Multiple spec files
The `spec` option SHALL accept a single path, a comma-separated string of paths, or an array of paths. The action SHALL expand each path individually and pass them to XcodeGen as one comma-separated `--spec` value.

#### Scenario: Array of specs
- **WHEN** a lane calls `xcodegen(spec: ["a/project.yml", "b/project.yml"])`
- **THEN** XcodeGen receives `--spec` with both absolute paths joined by a comma

#### Scenario: Comma-separated string
- **WHEN** a lane calls `xcodegen(spec: "a/project.yml,b/project.yml")`
- **THEN** XcodeGen receives the same `--spec` value as for the equivalent array

### Requirement: Return value and failure
The action SHALL return the output of the XcodeGen command to the lane, and SHALL fail the lane when XcodeGen exits with a non-zero status.

#### Scenario: Successful generation
- **WHEN** XcodeGen completes successfully
- **THEN** the action returns XcodeGen's output as a string

#### Scenario: Generation fails
- **WHEN** XcodeGen exits with a non-zero status
- **THEN** the lane fails

### Requirement: Available on every platform
The action SHALL be usable in lanes for any fastlane platform, not only iOS.

#### Scenario: macOS lane
- **WHEN** `xcodegen` is called inside a `platform :mac` block
- **THEN** the action runs

### Requirement: XcodeGen binary handling
The action SHALL accept the `install` and `minimum_version` options and SHALL locate, install, and version-check the XcodeGen binary as defined by the `xcodegen-executable` capability before running the generate command.

#### Scenario: Binary requirements not met
- **WHEN** the `xcodegen-executable` rules fail for the given options
- **THEN** the lane fails and the generate command is not run
