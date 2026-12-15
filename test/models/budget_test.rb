require "test_helper"

class BudgetTest < ActiveSupport::TestCase
  setup do
    @user = create_user
    @food = @user.categories.find_by!(name: "Alimentation")
    @budget = @user.budgets.create!(category: @food, limit_amount: 10_000)
  end

  def spend(amount)
    op = @user.operations.create!(kind: "expense", amount: amount, category: @food, occurred_on: Date.current)
    op.check_budget_alerts
  end

  # EF11 + RG5
  test "alerte à 80 % puis à 100 %, une seule fois par seuil et par mois" do
    assert_empty spend(5_000)
    assert_equal 1, spend(3_000).size          # 80 %
    assert_empty spend(500)                      # 85 % : pas de nouvelle alerte
    assert_equal 1, spend(2_000).size          # 105 %
    assert_empty spend(1_000)
    assert_equal 2, @user.notifications.count
  end
end
