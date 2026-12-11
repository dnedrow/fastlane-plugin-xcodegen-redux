require 'fastlane/action'
require 'fastlane_core/ui/ui'
require 'fastlane_core/command_executor'
require 'fastlane_core/configuration/config_item'

module Fastlane
  UI = FastlaneCore::UI unless Fastlane.const_defined?(:UI)

  module Helper
    class XcodegenHelper
      BINARY = "xcodegen".freeze
      FORMULA = "xcodegen".freeze

      # Returns the command to run, after applying the lookup, install and minimum version rules.
      def self.resolve_executable(params)
        custom = params[:executable]
        executable = custom || find_or_install(params[:install])
        ensure_minimum_version(executable, params[:minimum_version], upgradable: custom.nil? && params[:install])
        executable
      end

      def self.find_or_install(install)
        return BINARY if FastlaneCore::CommandExecutor.which(BINARY)

        unless install
          UI.user_error!("XcodeGen was not found on the PATH. Set the `executable` option to its location, or enable the `install` option to install it with Homebrew.")
        end
        unless FastlaneCore::CommandExecutor.which("brew")
          UI.user_error!("XcodeGen was not found on the PATH and Homebrew is not available to install it. Install XcodeGen manually or set the `executable` option.")
        end

        UI.message("XcodeGen was not found, installing it with Homebrew")
        Actions.sh("brew", "install", FORMULA)
        BINARY
      end

      def self.ensure_minimum_version(executable, minimum, upgradable:)
        return if minimum.to_s.empty?

        required = Gem::Version.new(minimum)
        found = installed_version!(executable)
        return if found >= required

        if upgradable && brew_managed?
          UI.message("XcodeGen #{found} is older than the required #{required}, upgrading it with Homebrew")
          Actions.sh("brew", "upgrade", FORMULA)
          found = installed_version!(executable)
          return if found >= required
        end

        UI.user_error!("XcodeGen #{found} was found, but version #{required} or newer is required.")
      end

      # The version reported by the given executable, or nil if it can't be parsed.
      def self.installed_version(executable)
        output = Actions.sh(executable, "--version", log: false)
        version = output.to_s[/\d+(\.\d+)+/]
        version && Gem::Version.new(version)
      end

      def self.installed_version!(executable)
        installed_version(executable) || UI.user_error!("The XcodeGen version could not be determined from `#{executable} --version`.")
      end

      def self.brew_managed?
        return false unless FastlaneCore::CommandExecutor.which("brew")

        managed = true
        Actions.sh("brew", "list", "--versions", FORMULA, log: false, error_callback: proc { managed = false })
        managed
      end

      def self.path_args(flag, value)
        value.to_s.empty? ? [] : [flag, File.expand_path(value)]
      end

      def self.flag_args(flag, enabled)
        enabled ? [flag] : []
      end

      # Accepts a path, a comma-separated string of paths or an array of paths.
      def self.spec_args(value)
        paths = Array(value).flat_map { |path| path.to_s.split(",") }.map(&:strip).reject(&:empty?)
        paths.empty? ? [] : ["--spec", paths.map { |path| File.expand_path(path) }.join(",")]
      end

      # Options common to all actions of this plugin, keyed by option name.
      def self.shared_options
        {
          executable: FastlaneCore::ConfigItem.new(key: :executable,
                                                   env_name: "XCODEGEN_EXECUTABLE",
                                                   description: "The path to the `xcodegen` executable. When set, XcodeGen is neither looked up on the PATH nor installed",
                                                   optional: true),
          spec: FastlaneCore::ConfigItem.new(key: :spec,
                                             env_name: "XCODEGEN_SPEC",
                                             description: "The path to the project spec file. Several spec files can be given as an array or a comma-separated string, so paths must not contain commas",
                                             type: Array,
                                             optional: true),
          project_root: FastlaneCore::ConfigItem.new(key: :project_root,
                                                     env_name: "XCODEGEN_PROJECT_ROOT",
                                                     description: "The path to the project root directory",
                                                     optional: true),
          quiet: FastlaneCore::ConfigItem.new(key: :quiet,
                                              env_name: "XCODEGEN_QUIET",
                                              description: "Whether to suppress informational and success messages",
                                              type: Boolean,
                                              default_value: false),
          no_env: FastlaneCore::ConfigItem.new(key: :no_env,
                                               env_name: "XCODEGEN_NO_ENV",
                                               description: "Whether to disable environment variable expansion in the spec",
                                               type: Boolean,
                                               default_value: false),
          install: FastlaneCore::ConfigItem.new(key: :install,
                                                env_name: "XCODEGEN_INSTALL",
                                                description: "Whether to install XcodeGen with Homebrew if it is missing, and to upgrade it if it is older than `minimum_version`",
                                                type: Boolean,
                                                default_value: true),
          minimum_version: FastlaneCore::ConfigItem.new(key: :minimum_version,
                                                        env_name: "XCODEGEN_MINIMUM_VERSION",
                                                        description: "The oldest XcodeGen version that is acceptable, e.g. `2.40.0`",
                                                        optional: true,
                                                        verify_block: proc do |value|
                                                          UI.user_error!("Invalid `minimum_version` '#{value}', expected a version number such as 2.40.0") unless Gem::Version.correct?(value)
                                                        end)
        }
      end
    end
  end
end
