require_relative "boot"

require "rails/all"

Bundler.require(*Rails.groups)

module MindAtPlay
  class Application < Rails::Application
    config.load_defaults 8.1
    config.autoload_lib(ignore: %w[assets tasks generators])

    # Languages: English is the default and the fallback. Locale files are
    # grouped in folders (config/locales/games/*.yml).
    config.i18n.available_locales = %i[en es pt ru fr ar]
    config.i18n.default_locale = :en
    config.i18n.fallbacks = [ :en ]
    config.i18n.load_path += Dir[Rails.root.join("config/locales/**/*.yml")]
  end
end
