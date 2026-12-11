# Tasks

## 1. Rename and repackage the gem

- [x] 1.1 `git mv` `lib/fastlane/plugin/xcodegen.rb` and `lib/fastlane/plugin/xcodegen/` to `xcodegen_redux.rb` and `xcodegen_redux/`, rename the module to `Fastlane::XcodegenRedux`, and set `VERSION = "1.0.0"`; verify `ruby -Ilib -e 'require "fastlane"; require "fastlane/plugin/xcodegen_redux"; puts Fastlane::XcodegenRedux::VERSION'` prints `1.0.0`
- [x] 1.2 Rename the gemspec to `fastlane-plugin-xcodegen_redux.gemspec` and update it per design decision 7 (name, homepage, authors, metadata, `required_ruby_version >= 3.0`, no `test_files`, no encoding comment, no `fastlane-plugin-brew`, no development dependencies); verify `gem build fastlane-plugin-xcodegen_redux.gemspec` succeeds with no warnings
- [x] 1.3 Move development dependencies into the `Gemfile` with current versions and update `fastlane/Pluginfile` handling; verify `bundle install` succeeds on Ruby 3.3
- [x] 1.4 Add the maintainer's copyright line to `LICENSE` beneath the original NovaTec notice; verify the original line is unchanged in `git diff`

## 2. Tooling and CI

- [x] 2.1 Replace `.rubocop.yml` with a configuration based on the current fastlane plugin template (`TargetRubyVersion: 3.0`, `rubocop-performance`, `rubocop-require_tools`); verify `bundle exec rubocop` runs to completion without configuration errors
- [ ] 2.2 Add `.github/workflows/test.yml` running `bundle exec rake` on Ruby 3.0, 3.1, 3.2, 3.3, and 3.4; verify the workflow file passes `actionlint` or a YAML parse and the job is green on a pushed branch
- [x] 2.3 Delete `.circleci/config.yml` and `.travis.yml`; verify `git ls-files` lists neither
- [x] 2.4 Update `.rspec` and `.gitignore` for the current toolchain (JUnit output path, `Gemfile.lock`, coverage, `.idea/`); verify `git status` is clean after a test run

## 3. Shared helper (xcodegen-executable)

- [x] 3.1 Implement `installed_version` in `Helper::XcodegenHelper` and add `spec/xcodegen_helper_spec.rb` examples for `Version: 2.49.0`, a bare `2.49.0`, and unparseable output; verify those examples pass
- [x] 3.2 Implement `resolve_executable` for the custom-executable, PATH lookup, `brew install xcodegen`, missing-brew, and `install: false` cases, with one example per scenario in the "Custom executable", "Default executable", "Automatic installation", and "Installation can be disabled" requirements; verify those examples pass
- [x] 3.3 Add the minimum-version check and `brew upgrade xcodegen` path to `resolve_executable`, with one example per scenario in the "Minimum version check" and "Upgrade when the version is too old" requirements; verify those examples pass
- [x] 3.4 Implement `path_args`, `spec_args`, and `shared_options` (typed `ConfigItem`s, `minimum_version` verify block, environment variable names from design decision 6) with examples for home-relative paths, paths with spaces, array specs, and comma-separated specs; verify those examples pass
- [x] 3.5 Remove the `require 'fastlane/plugin/brew'` usage and template `show_message` method; verify `grep -r "plugin/brew\|show_message" lib` returns nothing

## 4. Generate action (project-generation)

- [x] 4.1 Rework `XcodegenAction.run` to use the helper and build `[executable, "generate", *args]`, add `no_env` and `only_plists`, switch booleans to `type: Boolean`, and make `is_supported?` return true
- [x] 4.2 Rewrite `spec/xcodegen_action_spec.rb` to assert on the argument array passed to `Actions.sh`, with one example per scenario in `specs/project-generation/spec.md` (including env-var input, non-boolean flag rejection, return value, failure, and a `platform :mac` lane); verify `bundle exec rspec spec/xcodegen_action_spec.rb` passes
- [x] 4.3 Add `category`, `example_code`, and updated `details` / `authors` to the action; verify `bundle exec fastlane action xcodegen` lists all eleven options with their environment variables
- [x] 4.4 Update the README options section and example for the generate action, covering the new options and multi-spec input; verify every option printed by `fastlane action xcodegen` appears in the README

## 5. Dump action (spec-dump)

- [x] 5.1 Create `actions/xcodegen_dump_action.rb` using the helper, with `type` validation and `file` support
- [x] 5.2 Add `spec/xcodegen_dump_action_spec.rb` with one example per scenario in `specs/spec-dump/spec.md`; verify `bundle exec rspec spec/xcodegen_dump_action_spec.rb` passes
- [x] 5.3 Document `xcodegen_dump` in the README with an example and add a lane for it to `fastlane/Fastfile`; verify `bundle exec fastlane action xcodegen_dump` shows the documented options

## 6. Migration documentation

- [x] 6.1 Rewrite the README header, badge, install command (`fastlane add_plugin xcodegen_redux`), requirements (Ruby >= 3.0), and add a "Migrating from fastlane-plugin-xcodegen" section covering the Pluginfile change, the removed `brew tap`, and the explicit `generate` subcommand; verify the README contains no remaining references to the old gem name outside the migration and credit sections
- [x] 6.2 Add `CHANGELOG.md` with a 1.0.0 entry listing changes relative to upstream 1.1.0 and a release section in the README describing `bundle exec rake release`; verify the gemspec `changelog_uri` resolves to the file's path in the repository

## 7. Integration checks

- [x] 7.1 Run `bundle exec rake` and verify all specs pass and RuboCop reports no offenses
- [x] 7.2 Run `openspec validate republish-as-xcodegen-redux --strict` and verify it passes
- [x] 7.3 Build and install the gem locally, add it to a scratch project's Pluginfile, and verify that `xcodegen` and `xcodegen_dump(type: "summary")` run against a real `project.yml` with XcodeGen from Homebrew, and that `xcodegen(minimum_version: "999.0.0", install: false)` fails with the version error
- [x] 7.4 In the same scratch project, verify that a Fastfile written for `fastlane-plugin-xcodegen` 1.1.0 (the README example from that version) runs unchanged

## Workflow follow-up

- Resolve the design's open questions (repository rename, gemspec author and email) before running `rake release`.
- Publish 1.0.0 with `bundle exec rake release` once CI is green on the default branch.
- Archive the change after the release is verified on RubyGems.
