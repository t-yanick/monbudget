require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_view/railtie"
require "action_mailer/railtie"
require "rails/test_unit/railtie"

Bundler.require(*Rails.groups)

module MonBudget
  class Application < Rails::Application
    config.load_defaults 8.0

    config.autoload_lib(ignore: %w[assets tasks])

    # Application en français, heure du Cameroun, monnaie FCFA
    config.i18n.default_locale = :fr
    config.i18n.available_locales = [:fr]
    config.time_zone = "Africa/Douala"

    config.generators.system_tests = nil
  end
end
