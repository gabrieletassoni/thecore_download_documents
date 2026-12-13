# frozen_string_literal: true

require 'test_helper'

# What requiring the gem gives the host, and what it depends on.
class GemWiringTest < ActiveSupport::TestCase
  GEMSPEC = Gem::Specification.load(File.expand_path('../thecore_download_documents.gemspec', __dir__))

  test 'DLD-018 requiring the gem loads the helpers, Prawn, prawn-table and CSV, not RailsAdmin' do
    assert_respond_to ThecoreDownloadDocuments, :pdf_table
    assert_respond_to ThecoreDownloadDocuments, :csv_table
    assert defined?(Prawn::Document)
    assert defined?(Prawn::Table)
    assert defined?(CSV)
    assert_includes Rails.application.railties.map(&:class), ThecoreDownloadDocuments::Railtie
    assert_not defined?(RailsAdmin), 'RailsAdmin must not be loaded by this gem'
    assert_not defined?(ThecoreUiCommons), 'thecore_ui_commons must not be loaded by this gem'
  end

  test 'DLD-019 the runtime dependencies are rails, prawn, prawn-table, matrix and csv only' do
    assert_equal %w[csv matrix prawn prawn-table rails], GEMSPEC.runtime_dependencies.map(&:name).sort
  end

  test 'DLD-019 no initializer, rake task, route, migration, seed or translation of its own' do
    root = File.expand_path('..', __dir__)
    shipped = GEMSPEC.files.select { |file| File.file?(File.join(root, file)) }
                       .reject { |file| file.start_with?('lib/thecore_download_documents/') }

    assert_equal %w[MIT-LICENSE README.md Rakefile lib/thecore_download_documents.rb], shipped.sort
    assert_empty Dir[File.join(root, '{app,config,db}/**/*')]
  end
end
