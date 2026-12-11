describe Fastlane::Actions::XcodegenAction do
  let(:actions) { Fastlane::Actions }
  let(:user_error) { FastlaneCore::Interface::FastlaneError }

  before { stub_which("xcodegen" => "/opt/homebrew/bin/xcodegen", "brew" => "/opt/homebrew/bin/brew") }

  def expect_xcodegen(*args)
    expect(actions).to receive(:sh).with("xcodegen", "generate", *args).and_return("Shell Output")
  end

  describe "compatibility with fastlane-plugin-xcodegen" do
    it "runs generate without flags by default" do
      expect_xcodegen

      run_lane("xcodegen")
    end

    it "supports the options of the original plugin" do
      expect_xcodegen("--spec", "/tmp/project.yml", "--project", "/tmp/App", "--quiet", "--use-cache",
                      "--cache-path", "/tmp/cache", "--project-root", "/tmp/root")

      run_lane('xcodegen(spec: "/tmp/project.yml", project: "/tmp/App", quiet: true, use_cache: true, cache_path: "/tmp/cache", project_root: "/tmp/root")')
    end

    it "reads options from the original environment variables" do
      expect_xcodegen("--spec", "/tmp/env.yml", "--project", "/tmp/EnvApp", "--quiet", "--use-cache",
                      "--cache-path", "/tmp/env-cache", "--project-root", "/tmp/env-root")

      with_env("XCODEGEN_SPEC" => "/tmp/env.yml", "XCODEGEN_PROJECT" => "/tmp/EnvApp", "XCODEGEN_QUIET" => "true",
               "XCODEGEN_USE_CACHE" => "true", "XCODEGEN_CACHE_PATH" => "/tmp/env-cache", "XCODEGEN_PROJECT_ROOT" => "/tmp/env-root") do
        run_lane("xcodegen")
      end
    end

    it "reads the executable from the environment" do
      expect(actions).to receive(:sh).with("/tmp/bin/xcodegen", "generate")

      with_env("XCODEGEN_EXECUTABLE" => "/tmp/bin/xcodegen") { run_lane("xcodegen") }
    end
  end

  describe "paths" do
    it "expands a home-relative cache path" do
      expect_xcodegen("--cache-path", File.join(Dir.home, ".xcodegen/cache/MyProject"))

      run_lane('xcodegen(cache_path: "~/.xcodegen/cache/MyProject")')
    end

    it "expands relative paths" do
      expect_xcodegen("--spec", absolute("ios/project.yml"), "--project", absolute("ios"), "--project-root", absolute("ios"))

      run_lane('xcodegen(spec: "ios/project.yml", project: "ios", project_root: "ios")')
    end

    it "passes a path with spaces as a single argument" do
      expect_xcodegen("--project", "/tmp/My Project")

      run_lane('xcodegen(project: "/tmp/My Project")')
    end
  end

  describe "flags" do
    it "omits flags that are false" do
      expect_xcodegen

      run_lane("xcodegen(quiet: false, use_cache: false, no_env: false, only_plists: false)")
    end

    it "passes --no-env" do
      expect_xcodegen("--no-env")

      run_lane("xcodegen(no_env: true)")
    end

    it "passes --only-plists" do
      expect_xcodegen("--only-plists")

      run_lane("xcodegen(only_plists: true)")
    end

    it "rejects a non-boolean flag value" do
      expect(actions).not_to receive(:sh)

      expect { run_lane('xcodegen(quiet: "sometimes")') }.to raise_error(user_error, /quiet/)
    end
  end

  describe "multiple specs" do
    it "accepts an array" do
      expect_xcodegen("--spec", "/tmp/a/project.yml,/tmp/b/project.yml")

      run_lane('xcodegen(spec: ["/tmp/a/project.yml", "/tmp/b/project.yml"])')
    end

    it "accepts a comma-separated string" do
      expect_xcodegen("--spec", "/tmp/a/project.yml,/tmp/b/project.yml")

      run_lane('xcodegen(spec: "/tmp/a/project.yml,/tmp/b/project.yml")')
    end
  end

  describe "result" do
    it "returns the output of XcodeGen" do
      expect_xcodegen

      expect(run_lane("xcodegen")).to eq("Shell Output")
    end

    it "fails the lane when XcodeGen fails" do
      allow(actions).to receive(:sh).with("xcodegen", "generate").and_raise(FastlaneCore::Interface::FastlaneShellError.new)

      expect { run_lane("xcodegen") }.to raise_error(FastlaneCore::Interface::FastlaneShellError)
    end
  end

  describe "platforms" do
    %i(ios mac android).each do |platform|
      it "runs in a #{platform} lane" do
        expect_xcodegen

        run_lane("xcodegen", platform: platform)
      end
    end
  end

  describe "XcodeGen binary handling" do
    it "runs a custom executable without lookup or installation" do
      expect(FastlaneCore::CommandExecutor).not_to receive(:which)
      expect(actions).to receive(:sh).with("./bin/xcodegen", "generate", "--quiet").once

      run_lane('xcodegen(executable: "./bin/xcodegen", quiet: true)')
    end

    it "installs XcodeGen with Homebrew before generating when it is missing" do
      stub_which("brew" => "/opt/homebrew/bin/brew")
      expect(actions).to receive(:sh).with("brew", "install", "xcodegen").ordered
      expect(actions).to receive(:sh).with("xcodegen", "generate").ordered

      run_lane("xcodegen")
    end

    it "does not generate when XcodeGen is missing and install is disabled" do
      stub_which({})
      expect(actions).not_to receive(:sh)

      expect { run_lane("xcodegen(install: false)") }.to raise_error(user_error, /not found/)
    end

    it "reads install from the environment" do
      stub_which("brew" => "/opt/homebrew/bin/brew")
      expect(actions).not_to receive(:sh)

      with_env("XCODEGEN_INSTALL" => "false") do
        expect { run_lane("xcodegen") }.to raise_error(user_error, /not found/)
      end
    end

    it "does not generate when the minimum version is not met" do
      allow(actions).to receive(:sh).with("xcodegen", "--version", log: false).and_return("Version: 2.30.0")
      expect(actions).not_to receive(:sh).with("xcodegen", "generate", any_args)

      expect { run_lane('xcodegen(minimum_version: "2.40.0", install: false)') }.to raise_error(user_error, /2\.30\.0.*2\.40\.0/)
    end

    it "generates when the minimum version is met" do
      allow(actions).to receive(:sh).with("xcodegen", "--version", log: false).and_return("Version: 2.49.0")
      expect_xcodegen

      run_lane('xcodegen(minimum_version: "2.40.0")')
    end

    it "rejects a malformed minimum version" do
      expect(actions).not_to receive(:sh)

      expect { run_lane('xcodegen(minimum_version: "latest")') }.to raise_error(user_error, /minimum_version/)
    end
  end
end
