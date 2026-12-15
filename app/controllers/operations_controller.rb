class OperationsController < ApplicationController
  before_action :set_operation, only: %i[show edit update destroy]
  before_action :load_form_data, only: %i[new create edit update]

  # EF9 : recherche et filtres
  def index
    @period = PERIODS.key?(params[:period]) ? params[:period] : "month"
    @kind = Operation::KINDS.key?(params[:kind]) ? params[:kind] : nil
    @range = period_range(@period, from: params[:from], to: params[:to])

    scope = current_user.operations
    scope = scope.where(occurred_on: @range) if @range
    scope = scope.where(category_id: params[:category_id]) if params[:category_id].present?
    scope = scope.where(wallet_id: params[:wallet_id]) if params[:wallet_id].present?
    scope = scope.where("operations.amount >= ?", params[:min].to_s.gsub(/\D/, "").to_i) if params[:min].present?
    scope = scope.where("operations.amount <= ?", params[:max].to_s.gsub(/\D/, "").to_i) if params[:max].present?
    if params[:q].present?
      q = "%#{ActiveRecord::Base.sanitize_sql_like(params[:q].strip)}%"
      scope = scope.left_joins(:category).where("operations.note ILIKE :q OR categories.name ILIKE :q", q: q)
    end

    sums = scope.group("operations.kind").sum("operations.amount")
    @income_total = sums.fetch("income", 0)
    @expense_total = sums.fetch("expense", 0)

    scope = scope.where(kind: @kind) if @kind
    @count = scope.count
    @operations = scope.includes(:category, :wallet).recent_first.limit(300)
    @grouped = @operations.group_by(&:occurred_on)
    @categories = current_user.categories
    @wallets = current_user.wallets
    @filters_open = params.values_at(:category_id, :wallet_id, :min, :max).any?(&:present?) || @period == "custom"
  end

  def show; end

  def new
    kind = Operation::KINDS.key?(params[:kind]) ? params[:kind] : "expense"
    @operation = current_user.operations.new(kind: kind, occurred_on: Date.current, wallet: current_user.default_wallet)
  end

  def create
    @operation = current_user.operations.new(operation_params)
    respond_to do |format|
      if @operation.save
        alerts = @operation.check_budget_alerts
        format.html do
          flash_alerts(alerts)
          redirect_to dashboard_path, notice: "#{@operation.kind_label} de #{helpers.fcfa(@operation.amount)} enregistrée."
        end
        format.json { render json: { id: @operation.id, alerts: alerts }, status: :created }
      else
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: { errors: @operation.errors.full_messages }, status: :unprocessable_entity }
      end
    end
  end

  def edit; end

  def update
    if @operation.update(operation_params)
      flash_alerts(@operation.check_budget_alerts)
      redirect_to operation_path(@operation), notice: "Opération modifiée. Le solde a été recalculé."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @operation.destroy
    redirect_to operations_path, notice: "Opération supprimée.", status: :see_other
  end

  private

  # RG7 : uniquement ses propres opérations
  def set_operation
    @operation = current_user.operations.find(params[:id])
  end

  def load_form_data
    @expense_categories = current_user.categories.expense
    @income_categories = current_user.categories.income
    @wallets = current_user.wallets
  end

  def operation_params
    permitted = params.require(:operation).permit(:kind, :amount, :category_id, :wallet_id, :occurred_on, :note)
    # Le formulaire envoie deux listes de catégories (dépense / revenu) : on garde celle du type choisi
    if params[:operation][:kind] == "income" && params[:operation][:income_category_id].present?
      permitted[:category_id] = params[:operation][:income_category_id]
    elsif params[:operation][:kind] == "expense" && params[:operation][:expense_category_id].present?
      permitted[:category_id] = params[:operation][:expense_category_id]
    end
    permitted
  end
end
