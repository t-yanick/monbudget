class CategoriesController < ApplicationController
  before_action :set_category, only: %i[edit update destroy]

  # EF7 : catégories personnalisées
  def index
    @expense = current_user.categories.expense
    @income = current_user.categories.income
    @counts = current_user.operations.group(:category_id).count
    @category = current_user.categories.new(kind: params[:kind] || "expense", icon: "💳")
  end

  def create
    @category = current_user.categories.new(category_params)
    @category.position = current_user.categories.where(kind: @category.kind).maximum(:position).to_i + 1
    if @category.save
      redirect_to categories_path, notice: "Catégorie « #{@category.name} » créée."
    else
      index_data
      render :index, status: :unprocessable_entity
    end
  end

  def edit
    @operations_count = @category.operations.count
    @targets = current_user.categories.where(kind: @category.kind).where.not(id: @category.id)
  end

  def update
    if @category.update(category_params.except(:kind))
      redirect_to categories_path, notice: "Catégorie renommée."
    else
      @operations_count = @category.operations.count
      @targets = current_user.categories.where(kind: @category.kind).where.not(id: @category.id)
      render :edit, status: :unprocessable_entity
    end
  end

  # RG6 : une catégorie utilisée doit être réaffectée avant suppression
  def destroy
    if @category.operations.exists? || @category.recurring_operations.exists?
      target = current_user.categories.where(kind: @category.kind).where.not(id: @category.id)
                           .find_by(id: params[:target_id])
      unless target
        return redirect_to edit_category_path(@category),
                           alert: "Cette catégorie contient des opérations : choisissez une catégorie de remplacement."
      end
      @category.reassign_to!(target)
      redirect_to categories_path, notice: "Catégorie supprimée. Ses opérations sont maintenant dans « #{target.name} ».", status: :see_other
    else
      @category.destroy!
      redirect_to categories_path, notice: "Catégorie supprimée.", status: :see_other
    end
  end

  private

  def index_data
    @expense = current_user.categories.expense
    @income = current_user.categories.income
    @counts = current_user.operations.group(:category_id).count
  end

  def set_category
    @category = current_user.categories.find(params[:id])
  end

  def category_params
    params.require(:category).permit(:name, :kind, :icon)
  end
end
