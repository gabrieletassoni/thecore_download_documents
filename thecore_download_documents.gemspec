require_relative "lib/thecore_download_documents/version"

Gem::Specification.new do |spec|
  spec.name        = "thecore_download_documents"
  spec.version     = ThecoreDownloadDocuments::VERSION
  spec.authors     = ["Gabriele Tassoni"]
  spec.email       = ["gabriele.tassoni@gmail.com"]
  spec.homepage    = "https://github.com/gabrieletassoni/thecore_download_documents"
  spec.summary     = "Common methods to help exporting to csv, pdf documents."
  spec.description = "Thecore ATOM: helpers that render rows as a PDF table (with a header and a footer on every page) or as a CSV."
  spec.license     = "MIT"

  spec.files = Dir["{app,config,db,lib}/**/*", "MIT-LICENSE", "Rakefile", "README.md"]

  spec.metadata["source_code_uri"] = "https://github.com/gabrieletassoni/thecore_download_documents"

  spec.add_dependency "rails", ">= 8.1", "< 8.2"
  spec.add_dependency "thecore_ui_commons", "~> 3.0"
  # lib/thecore_download_documents.rb requires this directly; it was never declared here.
  spec.add_dependency "thecore_ui_rails_admin", "~> 3.0"
  spec.add_dependency "prawn", "~> 2.2"
  spec.add_dependency "prawn-table", "~> 0.2"
  spec.add_dependency "matrix", "~> 0.4"
  # lib/thecore_download_documents.rb requires csv, a bundled gem since Ruby 3.4.
  spec.add_dependency "csv", "~> 3.0"
end
