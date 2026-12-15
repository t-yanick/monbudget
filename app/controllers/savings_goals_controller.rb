class SavingsGoalsController < ApplicationController
  before_action :set_goal, only: %i[edit update destroy contribute]

  # EF12 : objectifs d'épargne
  def index
    @goals = current_user.savings_goals
  end

  def new
    @goal = current_user.savings_goals.new(target_date: Date.current.end_of_year)
  end

  def create
    @goal = current_user.savings_goals.new(goal_params)
    if @goal.save
      redirect_to savings_goals_path, notice: "Objectif « #{@goal.name} » créé."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @goal.update(goal_params)
      redirect_to savings_goals_path, notice: "Objectif modifié."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # Ajouter (ou retirer avec un montant négatif) de l'argent à l'objectif
  def contribute
    amount = params[:amount].to_s.gsub(/[^\d-]/, "").to_i
    if amount.zero?
      redirect_to savings_goals_path, alert: "Saisissez un montant."
    else
      new_total = [@goal.saved_amount + amount, 0].max
      @goal.update!(saved_amount: new_total)
      msg = @goal.reached? ? "Bravo ! Objectif « #{@goal.name} » atteint 🎉" : "Épargne mise à jour : #{helpers.fcfa(@goal.saved_amount)}."
      redirect_to savings_goals_path, notice: msg
    end
  end

  def destroy
    @goal.destroy
    redirect_to savings_goals_path, notice: "Objectif supprimé.", status: :see_other
  end

  private

  def set_goal
    @goal = current_user.savings_goals.find(params[:id])
  end

  def goal_params
    params.require(:savings_goal).permit(:name, :target_amount, :saved_amount, :target_date)
  end
end
