# frozen_string_literal: true

require "bundler/inline"

gemfile do
  source "https://rubygems.org"
  gem "rspec", "~> 3.13"
end

require "rspec/autorun"
require "fileutils"
require "json"
require "tmpdir"

SCRIPT = File.expand_path("require-review.rb", __dir__)
RECORD_APPROVAL = File.expand_path("record-approval.sh", __dir__)

RSpec.describe "require-review" do
  let(:temporary_directory) { Dir.mktmpdir }
  let(:repository) { File.join(temporary_directory, "repository") }
  let(:allowed) { raise_error(SystemExit).and output("").to_stdout }
  let(:denied) { raise_error(SystemExit).and output(/"permissionDecision":"deny"/).to_stdout }
  let(:worktree) { File.join(temporary_directory, "worktree") }

  def run(*command)
    system(*command, out: File::NULL, exception: true)
  end

  def run_hook(directory)
    allow($stdin).to receive(:read).and_return(JSON.generate({ cwd: directory, tool_input: { command: "git commit --message=Message" } }))
    load SCRIPT
  end

  around do |example|
    environment = ENV.to_h
    ENV["XDG_STATE_HOME"] = File.join(temporary_directory, "state")
    ENV["HERDR_ENV"] = "1"
    ENV.delete("HERDR_WORKSPACE_ID")
    example.run
  ensure
    ENV.replace(environment)
    FileUtils.remove_entry(temporary_directory)
  end

  before do
    Object.send(:remove_const, :DATABASE) if Object.const_defined?(:DATABASE)

    run("git", "init", "--quiet", repository)
    run("git", "-C", repository, "-c", "user.name=Spec", "-c", "user.email=spec@example.com", "commit", "--quiet", "--allow-empty", "--message=Commit")
    run("git", "-C", repository, "worktree", "add", "--quiet", "--detach", worktree)
    run(RECORD_APPROVAL, "--directory", repository)
  end

  context "when the commit is in the approved checkout" do
    it "allows the commit" do
      expect { run_hook(repository) }.to allowed
    end
  end

  context "when the approved checkout's path contains a quote" do
    let(:repository) { File.join(temporary_directory, "it's") }

    it "allows the commit" do
      expect { run_hook(repository) }.to allowed
    end
  end

  context "when the commit is in a subdirectory of the approved checkout" do
    before { FileUtils.mkdir_p(File.join(repository, "subdirectory")) }

    it "allows the commit" do
      expect { run_hook(File.join(repository, "subdirectory")) }.to allowed
    end
  end

  context "when the commit is in another checkout at the same HEAD" do
    it "denies the commit" do
      expect { run_hook(worktree) }.to denied
    end
  end
end
