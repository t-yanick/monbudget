class BudgetsController < ApplicationController
  before_action :set_budget, only: %i[edit update destroy]
  before_action :load_categories, only: %i[new create edit update]

  # EF11 : budgets mensuels par catégorie
  def index
    @month = parse_month(params[:month])
    @budgets = current_user.budgets.includes(:category).sort_by { |b| -b.percent_in(@month) }
    @lines = @budgets.map { |b| { budget: b, spent: b.spent_in(@month), percent: b.percent_in(@month) } }
    @total_limit = @budgets.sum(&:limit_amount)
    @total_spent = @lines.sum { |l| l[:spent] }
    @month_expense = current_user.operations.expenses.in_month(@month).sum(:amount)
    @goals = current_user.savings_goals
  end

  def new
    @budget = current_user.budgets.new(category_id: params[:category_id])
  end

  def create
    @budget = current_user.budgets.new(budget_params)
    if @budget.save
      flash_alerts(@budget.check_alerts!(Date.current))
      redirect_to budgets_path, notice: "Budget « #{@budget.category.name} » créé."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @budget.update(budget_params.except(:category_id))
      flash_alerts(@budget.check_alerts!(Date.current))
      redirect_to budgets_path, notice: "Budget modifié."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @budget.destroy
    redirect_to budgets_path, notice: "Budget supprimé.", status: :see_other
  end

  private

  def parse_month(value)
    Date.strptime(value.to_s, "%Y-%m")
  rescue ArgumentError
    Date.current.beginning_of_month
  end

  def set_budget
    @budget = current_user.budgets.find(params[:id])
  end

  def load_categories
    used = current_user.budgets.where.not(id: @budget&.id).pluck(:category_id)
    @categories = current_user.categories.expense.where.not(id: used)
  end

  def budget_params
    params.require(:budget).permit(:category_id, :limit_amount)
  end
end
