# Changelog

## 1.0.0

First release of `fastlane-plugin-xcodegen_redux`, a maintained continuation of
[`fastlane-plugin-xcodegen`](https://github.com/NovatecConsulting/fastlane-plugin-xcodegen) 1.1.0.
The `xcodegen` action keeps its name, options and environment variables, so existing Fastfiles work unchanged.

Changes relative to `fastlane-plugin-xcodegen` 1.1.0:

### Added

- `xcodegen_dump` action, wrapping `xcodegen dump`.
- `no_env` and `only_plists` options for `xcodegen`.
- `spec` accepts several spec files, as an array or a comma-separated string.
- `install` option (default `true`) to turn off the automatic Homebrew installation.
- `minimum_version` option to require a minimum XcodeGen version. A Homebrew-managed XcodeGen that is too old is upgraded when `install` is enabled.
- The actions can be used in lanes of any platform, not only iOS.

### Changed

- The gem is named `fastlane-plugin-xcodegen_redux` and its module is `Fastlane::XcodegenRedux`.
- XcodeGen is installed with `brew install xcodegen`. The `yonaskolb/XcodeGen` tap is no longer added.
- The `generate` subcommand is passed to XcodeGen explicitly. The behavior is the same, only the logged command line differs.
- A missing XcodeGen with no Homebrew available now fails with an explanatory error before anything is run.
- Ruby 3.0 or newer is required.

### Removed

- The runtime dependency on `fastlane-plugin-brew`.
