require "test_helper"

class FlowsTest < ActionDispatch::IntegrationTest
  test "inscription refusée avec un mot de passe trop court" do
    post signup_path, params: { user: { name: "Awa", email: "awa@example.com", password: "abc123", password_confirmation: "abc123" } }
    assert_response :unprocessable_entity
    assert_includes response.body, "8 caractères minimum, avec lettres et chiffres"
  end

  test "parcours : inscription, dépense, solde, suppression" do
    post signup_path, params: { user: { name: "Awa", email: "awa@example.com", password: "Secret123", password_confirmation: "Secret123" } }
    assert_redirected_to dashboard_path
    user = User.find_by!(email: "awa@example.com")
    salary = user.categories.find_by!(name: "Salaire")
    transport = user.categories.find_by!(name: "Transport")

    post operations_path, params: { operation: { kind: "income", amount: "50 000", income_category_id: salary.id, occurred_on: Date.current } }
    post operations_path, params: { operation: { kind: "expense", amount: "5000", expense_category_id: transport.id, occurred_on: Date.current } }
    get dashboard_path
    assert_includes response.body, "45 000 FCFA"

    op = user.operations.expenses.last
    delete operation_path(op)
    assert_equal 50_000, user.reload.balance
  end

  test "un utilisateur ne voit pas les opérations d'un autre (RG7)" do
    alice = User.create!(name: "Alice", email: "alice@example.com", password: "Secret123")
    bob = User.create!(name: "Bob", email: "bob@example.com", password: "Secret123")
    op = bob.operations.create!(kind: "expense", amount: 1000, category: bob.categories.expense.first, occurred_on: Date.current)
    sign_in alice
    get operation_path(op)
    assert_response :not_found
  end

  test "un compte bloqué ne peut pas se connecter" do
    user = User.create!(name: "Zoe", email: "zoe@example.com", password: "Secret123", blocked: true)
    sign_in user
    assert_response :unprocessable_entity
  end
end
