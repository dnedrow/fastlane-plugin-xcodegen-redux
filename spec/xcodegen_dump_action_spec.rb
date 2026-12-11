describe Fastlane::Actions::XcodegenDumpAction do
  let(:actions) { Fastlane::Actions }
  let(:user_error) { FastlaneCore::Interface::FastlaneError }

  before { stub_which("xcodegen" => "/opt/homebrew/bin/xcodegen", "brew" => "/opt/homebrew/bin/brew") }

  def expect_dump(*args)
    expect(actions).to receive(:sh).with("xcodegen", "dump", *args).and_return("name: App\n")
  end

  it "dumps without flags by default and returns the spec" do
    expect_dump

    expect(run_lane("xcodegen_dump")).to eq("name: App\n")
  end

  it "passes the spec and project root as absolute paths" do
    expect_dump("--spec", absolute("ios/project.yml"), "--project-root", absolute("ios"))

    run_lane('xcodegen_dump(spec: "ios/project.yml", project_root: "ios")')
  end

  it "supports multiple specs" do
    expect_dump("--spec", "/tmp/a/project.yml,/tmp/b/project.yml")

    run_lane('xcodegen_dump(spec: ["/tmp/a/project.yml", "/tmp/b/project.yml"])')
  end

  it "passes --no-env and --quiet" do
    expect_dump("--no-env", "--quiet")

    run_lane("xcodegen_dump(no_env: true, quiet: true)")
  end

  it "fails the lane when XcodeGen fails" do
    allow(actions).to receive(:sh).with("xcodegen", "dump").and_raise(FastlaneCore::Interface::FastlaneShellError.new)

    expect { run_lane("xcodegen_dump") }.to raise_error(FastlaneCore::Interface::FastlaneShellError)
  end

  describe "type" do
    Fastlane::Actions::XcodegenDumpAction::TYPES.each do |type|
      it "passes --type #{type}" do
        expect_dump("--type", type)

        run_lane("xcodegen_dump(type: '#{type}')")
      end
    end

    it "rejects an unsupported type without running XcodeGen" do
      expect(actions).not_to receive(:sh)

      expect { run_lane('xcodegen_dump(type: "xml")') }.to raise_error(user_error, /supported types are: yaml, json, summary, swift-dump, parsed-json, parsed-yaml/)
    end

    it "reads the type from the environment" do
      expect_dump("--type", "json")

      with_env("XCODEGEN_DUMP_TYPE" => "json") { run_lane("xcodegen_dump") }
    end
  end

  it "writes the dump to a file" do
    expect_dump("--file", absolute("build/spec.yml"))

    run_lane('xcodegen_dump(file: "build/spec.yml")')
  end

  describe "XcodeGen binary handling" do
    it "runs a custom executable" do
      expect(FastlaneCore::CommandExecutor).not_to receive(:which)
      expect(actions).to receive(:sh).with("./bin/xcodegen", "dump")

      run_lane('xcodegen_dump(executable: "./bin/xcodegen")')
    end

    it "does not dump when XcodeGen is missing and install is disabled" do
      stub_which({})
      expect(actions).not_to receive(:sh)

      expect { run_lane("xcodegen_dump(install: false)") }.to raise_error(user_error, /not found/)
    end

    it "does not dump when the minimum version is not met" do
      allow(actions).to receive(:sh).with("xcodegen", "--version", log: false).and_return("Version: 2.30.0")
      expect(actions).not_to receive(:sh).with("xcodegen", "dump", any_args)

      expect { run_lane('xcodegen_dump(minimum_version: "2.40.0", install: false)') }.to raise_error(user_error, /2\.30\.0.*2\.40\.0/)
    end
  end

  it "runs in a mac lane" do
    expect_dump

    run_lane("xcodegen_dump", platform: :mac)
  end
end
