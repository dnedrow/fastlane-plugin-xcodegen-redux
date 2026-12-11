# Proposal

## Why

`fastlane-plugin-xcodegen` 1.1.0 was last released in August 2021 and no longer matches current fastlane, Ruby, Homebrew, or XcodeGen: its auto-install taps a repository that Homebrew core has superseded, it uses deprecated `ConfigItem` options, it is limited to the iOS platform, and its lint and CI tooling targets end-of-life Ruby versions. Upstream is dormant, so this fork will be republished as a maintained, drop-in replacement gem.

## What Changes

- Publish the plugin as a new gem, `fastlane-plugin-xcodegen_redux` (module `Fastlane::XcodegenRedux`), retaining the original MIT copyright notice.
- Keep the lane action name `xcodegen` with all seven existing options and their `XCODEGEN_*` environment variables, so existing Fastfiles work unchanged.
- **BREAKING** (packaging only): users must replace the gem name in their Pluginfile; the old and new gems cannot be installed side by side because both define the `xcodegen` action.
- Replace the stale `brew tap` + `fastlane-plugin-brew` auto-install with a plain `brew install xcodegen`, and drop the `fastlane-plugin-brew` runtime dependency.
- Add an `install` option (default on) so the auto-install can be turned off in favor of a clear failure.
- Add a `minimum_version` option that verifies the resolved XcodeGen binary is recent enough.
- Add the missing generate flags `no_env` and `only_plists`.
- Accept multiple spec files (array or comma-separated string) for `spec`.
- Support the action on all platforms instead of iOS only.
- Add a new `xcodegen_dump` action that wraps `xcodegen dump`.
- Replace deprecated `is_string: false` with typed `ConfigItem` definitions.
- Modernize the gemspec, RuboCop setup, specs, and CI (GitHub Actions replacing CircleCI and Travis).
- Update the README, including a migration note for users of the original gem.

## Capabilities

### New Capabilities
- `project-generation`: The `xcodegen` action - how its options map to an `xcodegen generate` invocation, what it returns, and which platforms it supports.
- `spec-dump`: The `xcodegen_dump` action - dumping the resolved project spec to the lane or to a file.
- `xcodegen-executable`: How the XcodeGen binary is located, optionally installed through Homebrew, and checked against a minimum version; shared by both actions.

### Modified Capabilities

None. This repository has no existing specs.

## Impact

- **Gem identity**: gem name, require path (`fastlane/plugin/xcodegen_redux`), module name, gemspec metadata (homepage, authors, `required_ruby_version`), and version (1.0.0, fresh numbering for the new gem).
- **Code**: `lib/fastlane/plugin/xcodegen*` renamed; `xcodegen_action.rb` reworked; new `xcodegen_dump_action.rb`; `xcodegen_helper.rb` repurposed from unused boilerplate to shared logic.
- **Dependencies**: `fastlane-plugin-brew` removed; development dependencies moved to the `Gemfile` and updated (RuboCop pin of 0.49.1 lifted).
- **Tests**: `spec/` rewritten around the new helper and both actions.
- **CI**: `.circleci/config.yml` and `.travis.yml` removed; GitHub Actions workflow added.
- **Docs**: `README.md` and `LICENSE` updated.
- **Users**: existing Fastfiles are unaffected; Pluginfiles need a one-line change.
