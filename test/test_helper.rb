ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

class ActiveSupport::TestCase
  def create_user(name: "Test", email: "test#{SecureRandom.hex(3)}@example.com", password: "Secret123")
    User.create!(name: name, email: email, password: password)
  end
end

class ActionDispatch::IntegrationTest
  def sign_in(user, password: "Secret123")
    post login_path, params: { identifier: user.email, password: password }
  end
end
