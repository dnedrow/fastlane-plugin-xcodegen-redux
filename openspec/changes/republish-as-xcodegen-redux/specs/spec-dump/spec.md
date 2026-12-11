# Spec Delta

## Purpose

Lets a fastlane lane obtain the fully resolved XcodeGen project spec through the `xcodegen_dump` action, for inspection, diffing, or validation without generating a project.

## ADDED Requirements

### Requirement: Dump the resolved spec
The `xcodegen_dump` action SHALL run XcodeGen's dump command and return its output to the lane. It SHALL accept `spec`, `project_root`, `no_env`, and `quiet` with the same meaning, path handling, and multi-spec support as the `xcodegen` action.

#### Scenario: Default dump
- **WHEN** a lane calls `xcodegen_dump` with no arguments
- **THEN** XcodeGen's dump command runs with no additional flags and the action returns the dumped spec text

#### Scenario: Specific spec and root
- **WHEN** a lane calls `xcodegen_dump(spec: "ios/project.yml", project_root: "ios")`
- **THEN** XcodeGen's dump command receives `--spec` and `--project-root` as absolute paths

#### Scenario: Dump fails
- **WHEN** XcodeGen exits with a non-zero status
- **THEN** the lane fails

### Requirement: Dump format selection
The action SHALL accept a `type` option limited to `yaml`, `json`, `summary`, `swift-dump`, `parsed-json`, and `parsed-yaml`, and SHALL pass it to XcodeGen as `--type`. When `type` is omitted, no `--type` flag SHALL be passed.

#### Scenario: JSON dump
- **WHEN** a lane calls `xcodegen_dump(type: "json")`
- **THEN** XcodeGen's dump command runs with `--type json`

#### Scenario: Unsupported type
- **WHEN** a lane calls `xcodegen_dump(type: "xml")`
- **THEN** the lane fails with an error listing the supported types, and XcodeGen is not run

### Requirement: Dump to a file
The action SHALL accept a `file` option and, when given, SHALL pass it to XcodeGen as `--file` with the path expanded to an absolute path so that the dump is written there.

#### Scenario: File output
- **WHEN** a lane calls `xcodegen_dump(file: "build/spec.yml")`
- **THEN** XcodeGen's dump command runs with `--file` set to the absolute path of `build/spec.yml`

### Requirement: XcodeGen binary handling
The action SHALL accept the `executable`, `install`, and `minimum_version` options and SHALL locate, install, and version-check the XcodeGen binary as defined by the `xcodegen-executable` capability before running the dump command.

#### Scenario: Custom executable
- **WHEN** a lane calls `xcodegen_dump(executable: "./bin/xcodegen")`
- **THEN** the dump command is run with `./bin/xcodegen`

### Requirement: Available on every platform
The action SHALL be usable in lanes for any fastlane platform.

#### Scenario: macOS lane
- **WHEN** `xcodegen_dump` is called inside a `platform :mac` block
- **THEN** the action runs
