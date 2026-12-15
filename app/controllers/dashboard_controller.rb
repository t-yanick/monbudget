class DashboardController < ApplicationController
  def show
    @balance = current_user.balance
    @month = current_user.month_totals
    @top_categories = current_user.operations.expenses.in_month(Date.current)
                                  .joins(:category).group("categories.name", "categories.icon")
                                  .order("sum_amount DESC").limit(4).sum(:amount)
    @recent = current_user.operations.includes(:category).recent_first.limit(5)
    @goal = current_user.savings_goals.first
    @unread = current_user.unread_notifications_count
  end
end
