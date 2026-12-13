require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)
require "thecore_download_documents"

# A plain Rails app: since 3.2.0 (#9) this gem depends on no Thecore ATOM, so the Dummy app needs no
# Devise User, Ability or asset stubs.
module Dummy
  class Application < Rails::Application
    config.load_defaults Rails::VERSION::STRING.to_f
  end
end
