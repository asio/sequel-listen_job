# frozen_string_literal: true

require_relative 'lib/sequel/listen_job/version'

Gem::Specification.new do |spec|
  spec.name        = 'sequel-listen_job'
  spec.version     = Sequel::ListenJob::VERSION
  spec.authors     = ['Marcel Asio']
  spec.email       = ['listen_job@asio.se']

  spec.summary     = 'Sequel extension for PostgreSQL LISTEN/NOTIFY in a structured loop'
  spec.description = 'Adds Database#listen_job to Sequel, wrapping LISTEN/NOTIFY ' \
                     'with timeouts that fire the block, an optional warmup call, ' \
                     'and natural break-to-exit semantics. Built on Sequel\'s ' \
                     'native :loop and :after_listen hooks.'
  spec.license               = 'MIT'
  spec.required_ruby_version = '>= 3.4'

  spec.homepage = 'https://github.com/asio/sequel-listen_job'
  spec.metadata = {
    'homepage_uri'          => spec.homepage,
    'source_code_uri'       => spec.homepage,
    'changelog_uri'         => "#{spec.homepage}/blob/main/CHANGELOG.md",
    'rubygems_mfa_required' => 'true'
  }

  spec.files = Dir.glob(['lib/**/*.rb', 'README.md', 'CHANGELOG.md', 'LICENSE.txt'])
  spec.require_paths = ['lib']

  spec.add_dependency 'sequel', '>= 5.0'

  spec.add_development_dependency 'pg'
  spec.add_development_dependency 'rake',  '~> 13.0'
  spec.add_development_dependency 'rspec', '~> 3.13'
  spec.add_development_dependency 'rubocop', '~> 1.69'
  spec.add_development_dependency 'rubocop-performance', '~> 1.23'
  spec.add_development_dependency 'rubocop-rake', '~> 0.6'
  spec.add_development_dependency 'rubocop-rspec', '~> 3.3'
  spec.add_development_dependency 'rubocop-sequel', '~> 0.4'
end
