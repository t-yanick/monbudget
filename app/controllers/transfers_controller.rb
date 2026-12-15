class TransfersController < ApplicationController
  def create
    transfer = current_user.transfers.new(params.require(:transfer).permit(:from_wallet_id, :to_wallet_id, :amount, :occurred_on, :note))
    if transfer.save
      redirect_to wallets_path, notice: "Transfert de #{helpers.fcfa(transfer.amount)} enregistré."
    else
      redirect_to wallets_path, alert: transfer.errors.full_messages.to_sentence
    end
  end

  def destroy
    current_user.transfers.find(params[:id]).destroy
    redirect_to wallets_path, notice: "Transfert supprimé.", status: :see_other
  end
end
