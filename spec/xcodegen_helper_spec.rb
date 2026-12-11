describe Fastlane::Helper::XcodegenHelper do
  let(:actions) { Fastlane::Actions }
  let(:shell_error) { FastlaneCore::Interface::FastlaneShellError }
  let(:user_error) { FastlaneCore::Interface::FastlaneError }

  def stub_versions(*outputs, executable: "xcodegen")
    allow(actions).to receive(:sh).with(executable, "--version", log: false).and_return(*outputs)
  end

  def stub_brew_managed(managed)
    allow(actions).to receive(:sh).with("brew", "list", "--versions", "xcodegen", hash_including(log: false)) do |*_args, error_callback:, **|
      error_callback.call("Error: No such keg") unless managed
      managed ? "xcodegen 2.30.0" : ""
    end
  end

  describe ".installed_version" do
    it "parses XcodeGen's version output" do
      stub_versions("Version: 2.49.0\n")
      expect(described_class.installed_version("xcodegen")).to eq(Gem::Version.new("2.49.0"))
    end

    it "parses a bare version number" do
      stub_versions("2.49.0")
      expect(described_class.installed_version("xcodegen")).to eq(Gem::Version.new("2.49.0"))
    end

    it "returns nil for output without a version" do
      stub_versions("xcodegen: unknown option")
      expect(described_class.installed_version("xcodegen")).to be_nil
    end
  end

  describe ".resolve_executable" do
    context "with a custom executable" do
      it "uses it without any lookup or Homebrew command" do
        expect(FastlaneCore::CommandExecutor).not_to receive(:which)
        expect(actions).not_to receive(:sh)

        expect(described_class.resolve_executable(executable: "./bin/xcodegen", install: true)).to eq("./bin/xcodegen")
      end

      it "fails without Homebrew when it is older than the minimum version" do
        stub_versions("Version: 2.30.0", executable: "./bin/xcodegen")
        expect(actions).not_to receive(:sh).with("brew", any_args)

        expect do
          described_class.resolve_executable(executable: "./bin/xcodegen", install: true, minimum_version: "2.40.0")
        end.to raise_error(user_error, /2\.30\.0.*2\.40\.0/)
      end
    end

    context "when xcodegen is on the PATH" do
      before { stub_which("xcodegen" => "/opt/homebrew/bin/xcodegen", "brew" => "/opt/homebrew/bin/brew") }

      it "uses it and runs no Homebrew command" do
        expect(actions).not_to receive(:sh)

        expect(described_class.resolve_executable(install: true)).to eq("xcodegen")
      end

      it "does not check the version when no minimum version is given" do
        expect(actions).not_to receive(:sh).with("xcodegen", "--version", any_args)

        described_class.resolve_executable(install: true, minimum_version: nil)
      end

      it "accepts a sufficient version" do
        stub_versions("Version: 2.49.0")

        expect(described_class.resolve_executable(install: true, minimum_version: "2.40.0")).to eq("xcodegen")
      end

      it "accepts a version equal to the minimum" do
        stub_versions("Version: 2.40.0")

        expect(described_class.resolve_executable(install: true, minimum_version: "2.40.0")).to eq("xcodegen")
      end

      it "compares versions numerically" do
        stub_versions("Version: 2.9.0")
        stub_brew_managed(false)

        expect do
          described_class.resolve_executable(install: true, minimum_version: "2.10.0")
        end.to raise_error(user_error, /2\.9\.0.*2\.10\.0/)
      end

      it "fails when the version cannot be determined" do
        stub_versions("no idea")

        expect do
          described_class.resolve_executable(install: true, minimum_version: "2.40.0")
        end.to raise_error(user_error, /version could not be determined/)
      end

      it "upgrades a Homebrew-managed binary that is too old" do
        stub_versions("Version: 2.30.0", "Version: 2.49.0")
        stub_brew_managed(true)
        expect(actions).to receive(:sh).with("brew", "upgrade", "xcodegen")

        expect(described_class.resolve_executable(install: true, minimum_version: "2.40.0")).to eq("xcodegen")
      end

      it "fails when the version is still too old after upgrading" do
        stub_versions("Version: 2.30.0", "Version: 2.35.0")
        stub_brew_managed(true)
        expect(actions).to receive(:sh).with("brew", "upgrade", "xcodegen")

        expect do
          described_class.resolve_executable(install: true, minimum_version: "2.40.0")
        end.to raise_error(user_error, /2\.35\.0.*2\.40\.0/)
      end

      it "fails without Homebrew when install is disabled and the version is too old" do
        stub_versions("Version: 2.30.0")
        expect(actions).not_to receive(:sh).with("brew", any_args)

        expect do
          described_class.resolve_executable(install: false, minimum_version: "2.40.0")
        end.to raise_error(user_error, /2\.30\.0.*2\.40\.0/)
      end

      it "does not upgrade a binary that Homebrew does not manage" do
        stub_versions("Version: 2.30.0")
        stub_brew_managed(false)
        expect(actions).not_to receive(:sh).with("brew", "upgrade", any_args)

        expect do
          described_class.resolve_executable(install: true, minimum_version: "2.40.0")
        end.to raise_error(user_error, /2\.30\.0.*2\.40\.0/)
      end

      it "does not upgrade when Homebrew is not available" do
        stub_which("xcodegen" => "/usr/local/bin/xcodegen")
        stub_versions("Version: 2.30.0")
        expect(actions).not_to receive(:sh).with("brew", any_args)

        expect do
          described_class.resolve_executable(install: true, minimum_version: "2.40.0")
        end.to raise_error(user_error, /2\.30\.0.*2\.40\.0/)
      end
    end

    context "when xcodegen is not on the PATH" do
      it "installs it with Homebrew, without adding a tap" do
        stub_which("brew" => "/opt/homebrew/bin/brew")
        expect(actions).to receive(:sh).with("brew", "install", "xcodegen").once
        expect(actions).not_to receive(:sh).with("brew", "tap", any_args)

        expect(described_class.resolve_executable(install: true)).to eq("xcodegen")
      end

      it "fails when Homebrew is not available" do
        stub_which({})
        expect(actions).not_to receive(:sh)

        expect do
          described_class.resolve_executable(install: true)
        end.to raise_error(user_error, /not found.*Homebrew is not available/)
      end

      it "fails when the installation fails" do
        stub_which("brew" => "/opt/homebrew/bin/brew")
        allow(actions).to receive(:sh).with("brew", "install", "xcodegen").and_raise(shell_error.new)

        expect { described_class.resolve_executable(install: true) }.to raise_error(shell_error)
      end

      it "fails without Homebrew when install is disabled" do
        stub_which("brew" => "/opt/homebrew/bin/brew")
        expect(actions).not_to receive(:sh)

        expect do
          described_class.resolve_executable(install: false)
        end.to raise_error(user_error, /not found.*`executable`.*`install`/)
      end
    end
  end

  describe "argument building" do
    it "expands home-relative paths" do
      expect(described_class.path_args("--cache-path", "~/.xcodegen/cache")).to eq(["--cache-path", File.join(Dir.home, ".xcodegen/cache")])
    end

    it "keeps a path with spaces as one argument" do
      expect(described_class.path_args("--project", "/tmp/My Project")).to eq(["--project", "/tmp/My Project"])
    end

    it "omits a path option that is not set" do
      expect(described_class.path_args("--project", nil)).to eq([])
    end

    it "joins an array of specs with commas" do
      expect(described_class.spec_args(["/a/project.yml", "b/project.yml"])).to eq(["--spec", "/a/project.yml,#{File.expand_path('b/project.yml')}"])
    end

    it "treats a comma-separated string like an array" do
      expect(described_class.spec_args("a/project.yml, b/project.yml")).to eq(described_class.spec_args(["a/project.yml", "b/project.yml"]))
    end

    it "omits the spec when none is given" do
      expect(described_class.spec_args(nil)).to eq([])
      expect(described_class.spec_args([])).to eq([])
    end
  end

  describe "packaging" do
    it "does not depend on other gems at runtime" do
      gemspec = Gem::Specification.load(File.expand_path("../fastlane-plugin-xcodegen_redux.gemspec", __dir__))

      expect(gemspec.runtime_dependencies).to be_empty
    end

    it "provides both actions" do
      expect(Fastlane::XcodegenRedux.all_classes.map { |path| File.basename(path) }).to include("xcodegen_action.rb", "xcodegen_dump_action.rb")
    end
  end
end
