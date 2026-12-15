class StatsController < ApplicationController
  PERIODS = { "week" => "Semaine", "month" => "Mois", "year" => "Année" }.freeze
  COLORS = %w[#72c9a0 #4a86e8 #f2c14e #e8736b #9b6fd1 #4bb3c9 #f29e4c #8a9ba8 #c06c84 #6c8a3c].freeze

  def show
    @period = PERIODS.key?(params[:period]) ? params[:period] : "month"
    today = Date.current
    @range = case @period
             when "week" then today.beginning_of_week..today.end_of_week
             when "year" then today.beginning_of_year..today.end_of_year
             else today.beginning_of_month..today.end_of_month
             end

    ops = current_user.operations.where(occurred_on: @range)
    sums = ops.group(:kind).sum(:amount)
    @income = sums.fetch("income", 0)
    @expense = sums.fetch("expense", 0)
    @saving = @income - @expense

    # EF8 : total par catégorie, du plus grand au plus petit
    rows = ops.expenses.joins(:category).group("categories.id", "categories.name", "categories.icon").sum(:amount)
    @breakdown = rows.sort_by { |_, v| -v }.each_with_index.map do |((id, name, icon), total), i|
      { id: id, name: name, icon: icon, total: total, color: COLORS[i % COLORS.size],
        percent: @expense.zero? ? 0 : (total * 100.0 / @expense).round(1) }
    end
    @donut = donut_gradient(@breakdown)

    # Revenus et dépenses des 6 derniers mois
    start = (today << 5).beginning_of_month
    monthly = current_user.operations.where(occurred_on: start..today.end_of_month)
                          .group(Arel.sql("date_trunc('month', occurred_on)::date"), :kind).sum(:amount)
    @months = (0..5).map do |i|
      m = (start >> i)
      { label: I18n.l(m, format: "%b"), income: monthly.fetch([m, "income"], 0), expense: monthly.fetch([m, "expense"], 0) }
    end
    @bar_max = [@months.map { |m| [m[:income], m[:expense]].max }.max.to_i, 1].max

    # EF16 : comparaison avec le mois précédent
    current = current_user.operations.expenses.in_month(today).group(:category_id).sum(:amount)
    previous = current_user.operations.expenses.in_month(today << 1).group(:category_id).sum(:amount)
    cats = current_user.categories.where(id: current.keys | previous.keys).index_by(&:id)
    @comparison = (current.keys | previous.keys).map do |cid|
      now = current.fetch(cid, 0)
      before = previous.fetch(cid, 0)
      { category: cats[cid], now: now, before: before, diff: now - before,
        percent: before.zero? ? nil : ((now - before) * 100.0 / before).round }
    end.compact.sort_by { |r| -r[:now] }
    @compare_now = current.values.sum
    @compare_before = previous.values.sum
  end

  private

  def donut_gradient(rows)
    return "conic-gradient(#e6eef2 0 100%)" if rows.empty?

    acc = 0.0
    stops = rows.map do |r|
      from = acc
      acc += r[:percent]
      "#{r[:color]} #{from.round(2)}% #{[acc, 100].min.round(2)}%"
    end
    "conic-gradient(#{stops.join(', ')})"
  end
end
