require "test_helper"

class OperationTest < ActiveSupport::TestCase
  setup do
    @user = create_user
    @salary = @user.categories.find_by!(name: "Salaire")
    @transport = @user.categories.find_by!(name: "Transport")
  end

  # Critère EF2 + EF6
  test "une dépense de 5 000 fait passer le solde de 50 000 à 45 000" do
    @user.operations.create!(kind: "income", amount: 50_000, category: @salary, occurred_on: Date.current)
    assert_equal 50_000, @user.balance
    @user.operations.create!(kind: "expense", amount: "5 000", category: @transport, occurred_on: Date.current)
    assert_equal 45_000, @user.balance
  end

  # Critère EF2
  test "sans catégorie ou avec un montant de 0, l'enregistrement est bloqué" do
    op = @user.operations.new(kind: "expense", amount: 0, occurred_on: Date.current)
    assert_not op.valid?
    assert op.errors[:amount].any?
    assert op.errors[:category].any?
  end

  # Critère EF4
  test "corriger 50 000 en 5 000 recalcule le solde avec 45 000 d'écart" do
    @user.operations.create!(kind: "income", amount: 100_000, category: @salary, occurred_on: Date.current)
    op = @user.operations.create!(kind: "expense", amount: 50_000, category: @transport, occurred_on: Date.current)
    before = @user.balance
    op.update!(amount: 5_000)
    assert_equal 45_000, @user.balance - before
  end

  # RG4
  test "une date dans le futur est refusée" do
    op = @user.operations.new(kind: "expense", amount: 1000, category: @transport, occurred_on: Date.tomorrow)
    assert_not op.valid?
    assert op.errors[:occurred_on].any?
  end

  # RG1 / RG2
  test "montant décimal refusé et catégorie du bon type" do
    assert_not @user.operations.new(kind: "expense", amount: "10.5", category: @transport, occurred_on: Date.current).valid?
    assert_not @user.operations.new(kind: "expense", amount: 1000, category: @salary, occurred_on: Date.current).valid?
  end

  # RG7
  test "impossible d'utiliser la catégorie d'un autre utilisateur" do
    other = create_user
    op = @user.operations.new(kind: "expense", amount: 1000, category: other.categories.expense.first, occurred_on: Date.current)
    assert_not op.valid?
  end
end
