require "test_helper"

class LetterOpenerSetupTest < ActiveSupport::TestCase
  test "gem is declared in development group" do
    gemfile = Rails.root.join("Gemfile").read

    assert_includes gemfile, "group :development do"
    assert_includes gemfile, "gem \"letter_opener_web\""
  end

  test "development environment configures action mailer for letter opener" do
    development_config = Rails.root.join("config/environments/development.rb").read

    assert_includes development_config, "config.action_mailer.perform_deliveries = true"
    assert_includes development_config, "config.action_mailer.delivery_method = :letter_opener_web"
  end

  test "routes mount letter opener web in development" do
    routes = Rails.root.join("config/routes.rb").read

    assert_includes routes, "if Rails.env.development?"
    assert_includes routes, "mount LetterOpenerWeb::Engine, at: \"/letter_opener\""
  end

  test "readme documents the functional email preview flow" do
    readme = Rails.root.join("README.md").read

    assert_includes readme, "Visualizar emails em desenvolvimento (letter_opener_web)"
    assert_includes readme, "http://127.0.0.1:5000/letter_opener"
  end
end
