$LOAD_PATH.unshift(File.expand_path('../lib', __dir__))

require 'simplecov'

# SimpleCov.minimum_coverage 95
SimpleCov.start

# This module is only used to check the environment is currently a testing env
module SpecHelper
  XCODEGEN_ENV = %w(
    XCODEGEN_EXECUTABLE XCODEGEN_SPEC XCODEGEN_PROJECT XCODEGEN_QUIET XCODEGEN_USE_CACHE XCODEGEN_CACHE_PATH
    XCODEGEN_PROJECT_ROOT XCODEGEN_NO_ENV XCODEGEN_ONLY_PLISTS XCODEGEN_INSTALL XCODEGEN_MINIMUM_VERSION
    XCODEGEN_DUMP_TYPE XCODEGEN_DUMP_FILE
  ).freeze

  def run_lane(body, platform: nil)
    source = "lane :test do\n#{body}\nend"
    source = "platform :#{platform} do\n#{source}\nend" if platform
    Fastlane::FastFile.new.parse(source).runner.execute(:test, platform)
  end

  def with_env(values)
    values.each { |key, value| ENV[key] = value }
    yield
  ensure
    values.each_key { |key| ENV.delete(key) }
  end

  # Matches the absolute form of a relative path, whatever directory the lane runs in
  def absolute(relative_path)
    a_string_matching(%r{\A/.*/#{Regexp.escape(relative_path)}\z})
  end

  def stub_which(tools)
    allow(FastlaneCore::CommandExecutor).to receive(:which) { |tool| tools[tool] }
  end
end

require 'fastlane' # to import the Action super class
require 'fastlane/plugin/xcodegen_redux' # import the actual plugin

Fastlane.load_actions # load other actions (in case your plugin calls other actions or shared values)

RSpec.configure do |config|
  config.include(SpecHelper)

  config.around do |example|
    saved = SpecHelper::XCODEGEN_ENV.to_h { |key| [key, ENV.delete(key)] }
    example.run
  ensure
    saved.each { |key, value| ENV[key] = value }
  end
end
