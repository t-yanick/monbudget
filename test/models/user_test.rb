require "test_helper"

class UserTest < ActiveSupport::TestCase
  # Critère d'acceptation EF1
  test "un mot de passe de 6 caractères est refusé avec le message attendu" do
    user = User.new(name: "Awa", email: "awa@example.com", password: "abc123")
    assert_not user.valid?
    assert_includes user.errors[:password], "8 caractères minimum, avec lettres et chiffres"
  end

  test "un mot de passe sans chiffre est refusé" do
    user = User.new(name: "Awa", email: "awa@example.com", password: "abcdefgh")
    assert_not user.valid?
  end

  test "email ou téléphone obligatoire, et connexion par téléphone" do
    assert_not User.new(name: "X", password: "Secret123").valid?
    user = User.create!(name: "Paul", phone: "6 90 12 34 56", password: "Secret123")
    assert_equal user, User.find_by_identifier("690123456")
  end

  test "le mot de passe est stocké haché (ENF4)" do
    user = create_user
    assert_not_equal "Secret123", user.password_digest
    assert user.authenticate("Secret123")
  end

  test "les catégories par défaut sont créées à l'inscription (EF5)" do
    user = create_user
    names = user.categories.expense.pluck(:name)
    %w[Alimentation Transport Logement Santé Communication Loisirs Éducation Autres].each do |n|
      assert_includes names, n
    end
    assert user.wallets.any?
  end
end
