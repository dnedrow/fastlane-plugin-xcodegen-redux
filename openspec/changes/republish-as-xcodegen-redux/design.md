# Design

## Context

The plugin today is a single action (`lib/fastlane/plugin/xcodegen/actions/xcodegen_action.rb`, about 90 lines) plus an unused template helper. See proposal.md for motivation and the specs for required behavior. Constraints that shape the approach:

- fastlane only loads gems whose name starts with `fastlane-plugin-`, rejects hyphens in the remainder, derives the plugin module name from the gem name, and calls `<Module>.all_classes` to discover actions. The gem name therefore fixes the directory, require path, and module.
- Action names are global in fastlane and derive from the action file name, so keeping `xcodegen` means keeping `xcodegen_action.rb` / `XcodegenAction`.
- XcodeGen is in `homebrew/core`; `xcodegen --version` prints `Version: X.Y.Z`.
- Confirmed with the maintainer: gem name `fastlane-plugin-xcodegen_redux`, action name `xcodegen`, auto-install on by default via plain `brew`, version 1.0.0, Ruby >= 3.0, GitHub Actions CI, manual `rake release`.

## Goals / Non-Goals

**Goals:**
- One place for binary resolution, installation, version checking, and argument building, used by both actions.
- Shell interactions isolated behind a small surface so specs can stub them without relying on fastlane's test-mode echo of `sh`.
- A repository layout and toolchain matching what `fastlane new_plugin` generates today.

**Non-Goals:**
- Wrapping XcodeGen subcommands other than `generate` and `dump`.
- Installing XcodeGen by any means other than Homebrew (Mint, SPM, binary download).
- Automated release publishing.
- Keeping the old `Fastlane::Xcodegen` module or `fastlane/plugin/xcodegen` require path as aliases.

## Decisions

### 1. Layout follows the gem name

```
lib/fastlane/plugin/xcodegen_redux.rb            Fastlane::XcodegenRedux.all_classes
lib/fastlane/plugin/xcodegen_redux/version.rb    VERSION = "1.0.0"
lib/fastlane/plugin/xcodegen_redux/actions/xcodegen_action.rb
lib/fastlane/plugin/xcodegen_redux/actions/xcodegen_dump_action.rb
lib/fastlane/plugin/xcodegen_redux/helper/xcodegen_helper.rb
```

Files are moved with `git mv` to preserve history. Alternative considered: keep the old paths and only rename the gem. Rejected, because fastlane requires `fastlane/plugin/xcodegen_redux` and looks up `Fastlane::XcodegenRedux`.

### 2. The helper owns everything shared

`Helper::XcodegenHelper` gains:

- `resolve_executable(params)` - returns the command to run, applying the custom-executable, PATH lookup, install, and minimum-version rules from the `xcodegen-executable` spec.
- `installed_version(executable)` - runs `<executable> --version` quietly and extracts the first `\d+(\.\d+)+` match; returns nil if none.
- `path_args(flag, value)` / `spec_args(value)` - build expanded-path argument pairs, including the comma-joined multi-spec value.
- `shared_options` - the `ConfigItem` definitions common to both actions (`executable`, `spec`, `project_root`, `no_env`, `quiet`, `install`, `minimum_version`).

Each action's `run` becomes: resolve executable, assemble the argument array, `Actions.sh(*cmd)`. Alternative considered: a shared base action class. Rejected, because fastlane would try to register the base class as an action and the template convention is to share through helpers.

### 3. Binary lookup and Homebrew calls

- PATH lookup uses `FastlaneCore::CommandExecutor.which("xcodegen")` instead of shelling out to `which` with an error callback.
- Install is `Actions.sh("brew", "install", "xcodegen")`; upgrade is `Actions.sh("brew", "upgrade", "xcodegen")`. Both use the array form so nothing passes through a shell.
- "Managed by Homebrew" is decided by `brew list --versions xcodegen` exiting successfully.
- Absence of `brew` is detected with `CommandExecutor.which("brew")` before attempting an install or upgrade.

Alternative considered: keep `fastlane-plugin-brew`. Rejected: it is unmaintained and adds a runtime dependency for two one-line shell calls.

### 4. Version comparison

`Gem::Version` handles the comparison and `Gem::Version.correct?` validates `minimum_version` in a `verify_block`. The check runs only when `minimum_version` is set, so users who do not opt in pay no extra process spawn.

### 5. Explicit subcommands

The generate action passes `generate` explicitly rather than relying on it being XcodeGen's default command, so both actions build their command the same way (`[executable, subcommand, *args]`).

### 6. Option definitions

- Booleans use `type: Boolean` with `default_value: false` (`install` defaults to `true`), replacing `is_string: false`.
- `spec` uses `type: Array`. fastlane's `ConfigItem` converts a comma-separated string into an array for this type, which gives the String/Array/comma-separated behavior in the spec with no custom parsing; each element is then expanded and the result joined with commas.
- `type` on the dump action is validated in a `verify_block` against the six supported values.
- New environment variables: `XCODEGEN_NO_ENV`, `XCODEGEN_ONLY_PLISTS`, `XCODEGEN_INSTALL`, `XCODEGEN_MINIMUM_VERSION`, `XCODEGEN_DUMP_TYPE`, `XCODEGEN_DUMP_FILE`. Options shared by both actions use the same variable in each (for example `XCODEGEN_SPEC`).
- `is_supported?` returns `true`.
- Both actions declare `category` (`:project`), `example_code`, `return_type`, and `return_value`.

### 7. Packaging and tooling

- Gemspec: remove the encoding comment and `test_files`; set `required_ruby_version = '>= 3.0'`; add `metadata` (source, changelog, `rubygems_mfa_required`); update homepage and authors; list no development dependencies.
- `Gemfile`: development dependencies move here, unpinned except where needed: `fastlane`, `rake`, `rspec`, `rspec_junit_formatter`, `rubocop`, `rubocop-performance`, `rubocop-require_tools`, `simplecov`, `pry`.
- `.rubocop.yml`: regenerated from the current fastlane plugin template so cop names match current RuboCop, with `TargetRubyVersion: 3.0`.
- CI: `.github/workflows/test.yml` runs `bundle exec rake` on a Ruby matrix (3.0, 3.1, 3.2, 3.3, 3.4) on Ubuntu, since all shell calls are stubbed in specs. `.circleci/` and `.travis.yml` are deleted.
- Release: manual `bundle exec rake release`, documented in the README.

### 8. Spec strategy

Specs stub `Actions.sh`, `CommandExecutor.which`, and the helper's version probe, and assert on the exact argument array handed to `sh`. One file per unit: `xcodegen_helper_spec.rb`, `xcodegen_action_spec.rb`, `xcodegen_dump_action_spec.rb`. Each scenario in the specs maps to at least one example.

## Risks / Trade-offs

- [Old and new gems both installed define `xcodegen`] -> README migration section tells users to remove `fastlane-plugin-xcodegen` when adding the new gem.
- [`brew upgrade xcodegen` changes a developer's machine as a side effect of running a lane] -> Only happens when the user set `minimum_version`, left `install` on, and brew owns the binary; the action logs what it is doing before it does it. `install: false` disables it.
- [XcodeGen changes its `--version` output format] -> The parser takes the first dotted number rather than matching the `Version:` prefix; an unparseable result fails with a specific error instead of passing silently.
- [`type: Array` conversion splits on commas, so a path containing a comma cannot be expressed] -> Same limitation XcodeGen itself has for `--spec`; documented in the option description.
- [Ruby >= 3.0 excludes users running fastlane on macOS system Ruby 2.6] -> Accepted; stated in the README requirements.
- [Explicit `generate` subcommand changes the exact command line seen in logs] -> Behavior is identical; noted in the changelog.

## Migration Plan

1. Land the change on the fork's default branch with CI green.
2. `bundle exec rake release` to publish `fastlane-plugin-xcodegen_redux` 1.0.0.
3. Users replace `gem 'fastlane-plugin-xcodegen'` with `gem 'fastlane-plugin-xcodegen_redux'` in their Pluginfile and run `bundle install`; Fastfiles are unchanged.

Rollback for a user is reverting that Pluginfile line. A bad release is handled with `gem yank` and a patch release.

## Open Questions

- Should the GitHub repository be renamed to match the gem? This affects only the URLs in the gemspec and README.
- Which author name and contact email go in the gemspec alongside the original author credit?
