# frozen_string_literal: true

require_relative 'lib/sequel/listen_job/version'
require 'bundler/gem_tasks'
require 'rspec/core/rake_task'
require 'rubocop/rake_task'

RSpec::Core::RakeTask.new(:spec)
RuboCop::RakeTask.new

desc 'Reinstall from source: uninstall any installed sequel-listen_job, then build + install the current version'
task reinstall: :build do
  # Run gem in/out under the real (pre-Bundler) env so uninstall/install target
  # the global gem home, not the bundle's — otherwise `bundle exec rake reinstall`
  # can't find the installed gem and installs into the wrong GEM_HOME.
  Bundler.with_unbundled_env do
    sh 'gem uninstall sequel-listen_job --all --executables --force || true'
    sh "gem install pkg/sequel-listen_job-#{Sequel::ListenJob::VERSION}.gem"
  end
end

task default: %i[spec rubocop]
