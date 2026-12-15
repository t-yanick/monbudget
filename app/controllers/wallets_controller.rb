class WalletsController < ApplicationController
  before_action :set_wallet, only: %i[edit update destroy]

  # EF15 : plusieurs portefeuilles + transferts
  def index
    @wallets = current_user.wallets
    @transfer = current_user.transfers.new(occurred_on: Date.current)
    @transfers = current_user.transfers.includes(:from_wallet, :to_wallet).order(occurred_on: :desc, id: :desc).limit(20)
    @unassigned = current_user.operations.where(wallet_id: nil).group(:kind).sum(:amount)
  end

  def new
    @wallet = current_user.wallets.new(kind: "mobile_money")
  end

  def create
    @wallet = current_user.wallets.new(wallet_params)
    if @wallet.save
      redirect_to wallets_path, notice: "Portefeuille « #{@wallet.name} » créé."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @wallet.update(wallet_params)
      redirect_to wallets_path, notice: "Portefeuille modifié."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @wallet.destroy
      redirect_to wallets_path, notice: "Portefeuille supprimé.", status: :see_other
    else
      redirect_to wallets_path, alert: "Ce portefeuille est utilisé par des opérations ou des transferts : il ne peut pas être supprimé.", status: :see_other
    end
  end

  private

  def set_wallet
    @wallet = current_user.wallets.find(params[:id])
  end

  def wallet_params
    params.require(:wallet).permit(:name, :kind)
  end
end
