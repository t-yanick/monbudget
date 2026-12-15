class RecurringOperationsController < ApplicationController
  before_action :set_recurring, only: %i[edit update destroy]
  before_action :load_form_data, only: %i[new create edit update]

  # EF10 : opérations récurrentes
  def index
    @recurrings = current_user.recurring_operations.includes(:category, :wallet)
  end

  def new
    @recurring = current_user.recurring_operations.new(kind: params[:kind] || "expense", frequency: "monthly",
                                                       next_on: Date.current.next_month.beginning_of_month,
                                                       wallet: current_user.default_wallet)
  end

  def create
    @recurring = current_user.recurring_operations.new(recurring_params)
    if @recurring.save
      created = RecurringOperation.generate_due_for(current_user)
      extra = created.any? ? " #{created.size} opération(s) déjà échue(s) ajoutée(s)." : ""
      redirect_to recurring_operations_path, notice: "Opération récurrente programmée.#{extra}"
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @recurring.update(recurring_params)
      redirect_to recurring_operations_path, notice: "Opération récurrente modifiée."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @recurring.destroy
    redirect_to recurring_operations_path, notice: "Programmation supprimée (les opérations déjà créées sont conservées).", status: :see_other
  end

  private

  def set_recurring
    @recurring = current_user.recurring_operations.find(params[:id])
  end

  def load_form_data
    @categories = current_user.categories
    @wallets = current_user.wallets
  end

  def recurring_params
    params.require(:recurring_operation).permit(:kind, :amount, :category_id, :wallet_id, :note, :frequency, :next_on, :active)
  end
end
