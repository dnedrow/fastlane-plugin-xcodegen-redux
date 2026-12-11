require 'fastlane/action'
require 'fastlane_core/configuration/config_item'
require_relative '../helper/xcodegen_helper'

module Fastlane
  module Actions
    class XcodegenAction < Action
      def self.run(params)
        helper = Helper::XcodegenHelper

        cmd = [helper.resolve_executable(params), "generate"]
        cmd += helper.spec_args(params[:spec])
        cmd += helper.path_args("--project", params[:project])
        cmd += helper.flag_args("--quiet", params[:quiet])
        cmd += helper.flag_args("--use-cache", params[:use_cache])
        cmd += helper.path_args("--cache-path", params[:cache_path])
        cmd += helper.path_args("--project-root", params[:project_root])
        cmd += helper.flag_args("--no-env", params[:no_env])
        cmd += helper.flag_args("--only-plists", params[:only_plists])

        Actions.sh(*cmd)
      end

      def self.description
        "Generates an Xcode project with XcodeGen"
      end

      def self.authors
        ["Michael Ruhl", "David Nedrow"]
      end

      def self.details
        [
          "Runs `xcodegen generate` for the project.",
          "If XcodeGen is not available it is installed with Homebrew, unless `install` is false or `executable` is set."
        ].join("\n")
      end

      def self.return_type
        :string
      end

      def self.return_value
        "Raw shell output of the `xcodegen generate` command."
      end

      def self.available_options
        shared = Helper::XcodegenHelper.shared_options
        [
          shared[:executable],
          shared[:spec],
          FastlaneCore::ConfigItem.new(key: :project,
                                       env_name: "XCODEGEN_PROJECT",
                                       description: "The path to the folder where the project should be generated",
                                       optional: true),
          shared[:quiet],
          FastlaneCore::ConfigItem.new(key: :use_cache,
                                       env_name: "XCODEGEN_USE_CACHE",
                                       description: "Used to prevent unnecessarily generating the project",
                                       type: Boolean,
                                       default_value: false),
          FastlaneCore::ConfigItem.new(key: :cache_path,
                                       env_name: "XCODEGEN_CACHE_PATH",
                                       description: "A custom path to use for your cache file",
                                       optional: true),
          shared[:project_root],
          shared[:no_env],
          FastlaneCore::ConfigItem.new(key: :only_plists,
                                       env_name: "XCODEGEN_ONLY_PLISTS",
                                       description: "Whether to generate only the plist files",
                                       type: Boolean,
                                       default_value: false),
          shared[:install],
          shared[:minimum_version]
        ]
      end

      def self.example_code
        [
          'xcodegen',
          'xcodegen(
            spec: "App/project.yml",
            project: "App",
            use_cache: true,
            minimum_version: "2.40.0"
          )',
          'xcodegen(spec: ["App/project.yml", "Extensions/project.yml"], quiet: true)'
        ]
      end

      def self.category
        :project
      end

      def self.is_supported?(platform)
        true
      end
    end
  end
end
