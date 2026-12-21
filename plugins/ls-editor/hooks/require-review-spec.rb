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
DISABLE_REVIEW = File.expand_path("../skills/disable-review/scripts/disable-review.sh", __dir__)
HANDS_OFF = File.expand_path("../skills/hands-off/scripts/hands-off.sh", __dir__)
HANDS_ON = File.expand_path("../skills/hands-off/scripts/hands-on.sh", __dir__)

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

  context "when review is disabled for the workspace" do
    before do
      ENV["HERDR_WORKSPACE_ID"] = "workspace"
      run(DISABLE_REVIEW)
    end

    it "allows a commit that hasn't been reviewed" do
      expect { run_hook(worktree) }.to allowed
    end

    context "when the suspension has expired" do
      before do
        database = File.join(ENV.fetch("XDG_STATE_HOME"), "agent-toolkit", "ls-editor", "reviews.db")
        run("sqlite3", database, "UPDATE disabled_reviews SET expires_at = strftime('%s', 'now') - 1;")
      end

      it "denies a commit that hasn't been reviewed" do
        expect { run_hook(worktree) }.to denied
      end
    end
  end

  context "when hands-off is running in the workspace" do
    before do
      ENV["HERDR_WORKSPACE_ID"] = "workspace"
      run(HANDS_OFF)
    end

    it "allows a commit that hasn't been reviewed" do
      expect { run_hook(worktree) }.to allowed
    end

    context "when two hours have passed" do
      before do
        database = File.join(ENV.fetch("XDG_STATE_HOME"), "agent-toolkit", "ls-editor", "reviews.db")
        run("sqlite3", database, "UPDATE disabled_reviews SET expires_at = expires_at - 2 * 3600;")
      end

      it "allows a commit that hasn't been reviewed" do
        expect { run_hook(worktree) }.to allowed
      end
    end

    context "when the workspace is hands-on again" do
      before { run(HANDS_ON) }

      it "denies a commit that hasn't been reviewed" do
        expect { run_hook(worktree) }.to denied
      end
    end
  end
end
