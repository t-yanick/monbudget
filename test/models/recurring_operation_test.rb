require "test_helper"

class RecurringOperationTest < ActiveSupport::TestCase
  # EF10
  test "le système crée les opérations échues et avance la date" do
    user = create_user
    rent = user.categories.find_by!(name: "Logement")
    rec = user.recurring_operations.create!(kind: "expense", amount: 50_000, category: rent,
                                            frequency: "monthly", next_on: Date.new(2026, 1, 31))
    created = RecurringOperation.generate_due_for(user, today: Date.new(2026, 3, 31))
    assert_equal [Date.new(2026, 1, 31), Date.new(2026, 2, 28), Date.new(2026, 3, 31)], created.map(&:occurred_on)
    assert_equal Date.new(2026, 4, 30), rec.reload.next_on
  end
end
