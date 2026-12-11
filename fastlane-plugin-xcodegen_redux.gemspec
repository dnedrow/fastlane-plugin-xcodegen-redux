lib = File.expand_path("lib", __dir__)
$LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)
require 'fastlane/plugin/xcodegen_redux/version'

Gem::Specification.new do |spec|
  spec.name          = 'fastlane-plugin-xcodegen_redux'
  spec.version       = Fastlane::XcodegenRedux::VERSION
  spec.authors       = ['David Nedrow', 'Michael Ruhl']

  spec.summary       = 'Run XcodeGen from fastlane'
  spec.description   = 'A maintained, drop-in replacement for fastlane-plugin-xcodegen. ' \
                       'Provides the xcodegen and xcodegen_dump actions.'
  spec.homepage      = "https://github.com/dnedrow/fastlane-plugin-xcodegen"
  spec.license       = "MIT"

  spec.files         = Dir["lib/**/*"] + %w(README.md LICENSE CHANGELOG.md)
  spec.require_paths = ['lib']
  spec.required_ruby_version = '>= 3.0'

  spec.metadata = {
    'source_code_uri' => spec.homepage,
    'changelog_uri' => "#{spec.homepage}/blob/master/CHANGELOG.md",
    'bug_tracker_uri' => "#{spec.homepage}/issues",
    'rubygems_mfa_required' => 'true'
  }

  # Don't add a dependency to fastlane or fastlane_re
  # since this would cause a circular dependency
end
