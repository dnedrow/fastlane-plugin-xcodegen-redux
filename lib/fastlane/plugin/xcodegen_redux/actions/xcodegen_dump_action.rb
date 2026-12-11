require 'fastlane/action'
require 'fastlane_core/ui/ui'
require 'fastlane_core/configuration/config_item'
require_relative '../helper/xcodegen_helper'

module Fastlane
  module Actions
    class XcodegenDumpAction < Action
      TYPES = %w(yaml json summary swift-dump parsed-json parsed-yaml).freeze

      def self.run(params)
        helper = Helper::XcodegenHelper

        cmd = [helper.resolve_executable(params), "dump"]
        cmd += helper.spec_args(params[:spec])
        cmd += helper.path_args("--project-root", params[:project_root])
        cmd += ["--type", params[:type]] if params[:type]
        cmd += helper.path_args("--file", params[:file])
        cmd += helper.flag_args("--no-env", params[:no_env])
        cmd += helper.flag_args("--quiet", params[:quiet])

        Actions.sh(*cmd)
      end

      def self.description
        "Dumps the resolved XcodeGen project spec"
      end

      def self.authors
        ["David Nedrow"]
      end

      def self.details
        [
          "Runs `xcodegen dump` and returns the resolved project spec, or writes it to `file`.",
          "If XcodeGen is not available it is installed with Homebrew, unless `install` is false or `executable` is set."
        ].join("\n")
      end

      def self.return_type
        :string
      end

      def self.return_value
        "Raw shell output of the `xcodegen dump` command. This is the dumped spec unless `file` is set."
      end

      def self.available_options
        shared = Helper::XcodegenHelper.shared_options
        [
          shared[:executable],
          shared[:spec],
          shared[:project_root],
          FastlaneCore::ConfigItem.new(key: :type,
                                       env_name: "XCODEGEN_DUMP_TYPE",
                                       description: "The type of dump to output, one of: #{TYPES.join(', ')}. Defaults to XcodeGen's default (yaml)",
                                       optional: true,
                                       verify_block: proc do |value|
                                         UI.user_error!("Unsupported dump type '#{value}', supported types are: #{TYPES.join(', ')}") unless TYPES.include?(value)
                                       end),
          FastlaneCore::ConfigItem.new(key: :file,
                                       env_name: "XCODEGEN_DUMP_FILE",
                                       description: "The path of a file to write the dump to instead of returning it",
                                       optional: true),
          shared[:no_env],
          shared[:quiet],
          shared[:install],
          shared[:minimum_version]
        ]
      end

      def self.example_code
        [
          'spec = xcodegen_dump',
          'xcodegen_dump(spec: "App/project.yml", type: "json", file: "build/spec.json")',
          'UI.message(xcodegen_dump(type: "summary"))'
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
