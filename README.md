# *This is a "fork" of the original `xcodegen` Fastlane plugin that hasn't been maintained in years. It is a work in progress, so use at your own risk. ;)

# xcodegen_redux plugin

[![fastlane Plugin Badge](https://rawcdn.githack.com/fastlane/fastlane/master/fastlane/assets/plugin-badge.svg)](https://rubygems.org/gems/fastlane-plugin-xcodegen_redux)

A maintained, drop-in replacement for [`fastlane-plugin-xcodegen`](https://github.com/NovatecConsulting/fastlane-plugin-xcodegen).

## Getting Started

This project is a [_fastlane_](https://github.com/fastlane/fastlane) plugin. To get started with `fastlane-plugin-xcodegen_redux`, add it to your project by running:

```bash
fastlane add_plugin xcodegen_redux
```

### Requirements

- Ruby 3.0 or newer
- [_XcodeGen_](https://github.com/yonaskolb/XcodeGen). If it is missing, the plugin installs it with [Homebrew](https://brew.sh) unless told otherwise (see [Finding and installing XcodeGen](#finding-and-installing-xcodegen)).

## About XcodeGen

[_XcodeGen_](https://github.com/yonaskolb/XcodeGen) generates an Xcode project from a spec written in YAML or JSON.

## Actions

### xcodegen

Runs `xcodegen generate` and returns its output.

```ruby
xcodegen(
  spec: "PATH/project.yml",
  project: "PATH",
  quiet: true,
  use_cache: true,
  cache_path: "~/.xcodegen/cache/MyProject",
  project_root: "../",
  minimum_version: "2.40.0"
)
```

| Option | Environment variable | Description | Default |
| --- | --- | --- | --- |
| `executable` | `XCODEGEN_EXECUTABLE` | The path to the `xcodegen` executable. When set, XcodeGen is neither looked up on the `PATH` nor installed | |
| `spec` | `XCODEGEN_SPEC` | The path to the project spec file, or several of them (see below) | |
| `project` | `XCODEGEN_PROJECT` | The path to the folder where the project should be generated | |
| `quiet` | `XCODEGEN_QUIET` | Whether to suppress informational and success messages | `false` |
| `use_cache` | `XCODEGEN_USE_CACHE` | Used to prevent unnecessarily generating the project | `false` |
| `cache_path` | `XCODEGEN_CACHE_PATH` | A custom path to use for your cache file | |
| `project_root` | `XCODEGEN_PROJECT_ROOT` | The path to the project root directory | |
| `no_env` | `XCODEGEN_NO_ENV` | Whether to disable environment variable expansion in the spec | `false` |
| `only_plists` | `XCODEGEN_ONLY_PLISTS` | Whether to generate only the plist files | `false` |
| `install` | `XCODEGEN_INSTALL` | Whether to install XcodeGen with Homebrew if it is missing, and to upgrade it if it is older than `minimum_version` | `true` |
| `minimum_version` | `XCODEGEN_MINIMUM_VERSION` | The oldest XcodeGen version that is acceptable, e.g. `2.40.0` | |

Paths are expanded to absolute paths before they are passed to XcodeGen.

Several spec files can be given as an array or as a comma-separated string. Because of this, a spec path must not contain a comma.

```ruby
xcodegen(spec: ["App/project.yml", "Extensions/project.yml"])
xcodegen(spec: "App/project.yml,Extensions/project.yml")
```

### xcodegen_dump

Runs `xcodegen dump` and returns the resolved project spec, or writes it to a file.

```ruby
summary = xcodegen_dump(type: "summary")

xcodegen_dump(
  spec: "PATH/project.yml",
  type: "json",
  file: "build/spec.json"
)
```

| Option | Environment variable | Description | Default |
| --- | --- | --- | --- |
| `executable` | `XCODEGEN_EXECUTABLE` | The path to the `xcodegen` executable | |
| `spec` | `XCODEGEN_SPEC` | The path to the project spec file, or several of them | |
| `project_root` | `XCODEGEN_PROJECT_ROOT` | The path to the project root directory | |
| `type` | `XCODEGEN_DUMP_TYPE` | The type of dump: `yaml`, `json`, `summary`, `swift-dump`, `parsed-json` or `parsed-yaml` | XcodeGen's default (`yaml`) |
| `file` | `XCODEGEN_DUMP_FILE` | The path of a file to write the dump to instead of returning it | |
| `no_env` | `XCODEGEN_NO_ENV` | Whether to disable environment variable expansion in the spec | `false` |
| `quiet` | `XCODEGEN_QUIET` | Whether to suppress informational and success messages | `false` |
| `install` | `XCODEGEN_INSTALL` | Whether to install or upgrade XcodeGen with Homebrew when needed | `true` |
| `minimum_version` | `XCODEGEN_MINIMUM_VERSION` | The oldest XcodeGen version that is acceptable | |

## Finding and installing XcodeGen

Both actions find XcodeGen the same way:

1. If `executable` is set, that executable is used as is. Nothing is looked up or installed.
2. Otherwise `xcodegen` from the `PATH` is used.
3. If it is not on the `PATH` and `install` is `true` (the default), it is installed with `brew install xcodegen`. With `install: false` the lane fails instead.

If `minimum_version` is set, the version reported by `xcodegen --version` must be at least that version. When it is older, XcodeGen was installed with Homebrew, `install` is `true` and no `executable` is set, the plugin runs `brew upgrade xcodegen` and checks again. In every other case the lane fails with the found and required versions.

To make sure a lane never changes the machine it runs on, for example on CI, use `install: false` or set `XCODEGEN_INSTALL=false`.

## Migrating from fastlane-plugin-xcodegen

Replace the gem in your `fastlane/Pluginfile` and run `bundle install`:

```diff
-gem 'fastlane-plugin-xcodegen'
+gem 'fastlane-plugin-xcodegen_redux'
```

Remove the old gem rather than keeping both, because both define the `xcodegen` action. Your Fastfile does not need to change: the action name, its options and its environment variables are the same.

What behaves differently:

- XcodeGen is installed with a plain `brew install xcodegen`. The `yonaskolb/XcodeGen` tap is no longer added and `fastlane-plugin-brew` is no longer required.
- The command is run as `xcodegen generate ...` instead of `xcodegen ...`. XcodeGen treats both the same, only the logged command line differs.
- Ruby 3.0 or newer is required.

See the [changelog](CHANGELOG.md) for everything that is new.

## Run tests for this plugin

To run both the tests, and code style validation, run

```
bundle exec rake
```

To automatically fix many of the styling issues, use
```
bundle exec rubocop -a
```

## Releasing

1. Update the version in `lib/fastlane/plugin/xcodegen_redux/version.rb` and add an entry to `CHANGELOG.md`.
2. Commit, and make sure the tests pass on the default branch.
3. Run `bundle exec rake release`. This tags the version, builds the gem and pushes it to RubyGems.

## Credits

This plugin is based on [`fastlane-plugin-xcodegen`](https://github.com/NovatecConsulting/fastlane-plugin-xcodegen) by Michael Ruhl and NovaTec Consulting GmbH.

## Issues and Feedback

For any other issues and feedback about this plugin, please submit it to this repository.

## Troubleshooting

If you have trouble using plugins, check out the [Plugins Troubleshooting](https://docs.fastlane.tools/plugins/plugins-troubleshooting/) guide.

## Using _fastlane_ Plugins

For more information about how the `fastlane` plugin system works, check out the [Plugins documentation](https://docs.fastlane.tools/plugins/create-plugin/).

## About _fastlane_

_fastlane_ is the easiest way to automate beta deployments and releases for your iOS and Android apps. To learn more, check out [fastlane.tools](https://fastlane.tools).
