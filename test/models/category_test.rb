require "test_helper"

class CategoryTest < ActiveSupport::TestCase
  # RG6
  test "une catégorie utilisée ne peut être supprimée qu'après réaffectation" do
    user = create_user
    custom = user.categories.create!(name: "Tontine", kind: "expense", icon: "💰")
    other = user.categories.find_by!(name: "Autres")
    op = user.operations.create!(kind: "expense", amount: 2000, category: custom, occurred_on: Date.current)

    assert_not custom.destroy
    custom.reassign_to!(other)
    assert_equal other, op.reload.category
  end
end
