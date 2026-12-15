class Transfer < ApplicationRecord
  belongs_to :user
  belongs_to :from_wallet, class_name: "Wallet"
  belongs_to :to_wallet, class_name: "Wallet"

  fcfa_attribute :amount

  validates :amount, numericality: { only_integer: true, greater_than: 0,
                                     message: "doit être un nombre entier supérieur à 0" }
  validates :occurred_on, presence: true
  validate :distinct_wallets_of_user

  private

  def distinct_wallets_of_user
    errors.add(:to_wallet, "doit être différent du portefeuille de départ") if from_wallet_id == to_wallet_id
    [from_wallet, to_wallet].compact.each do |w|
      errors.add(:base, "Portefeuille invalide") unless w.user_id == user_id
    end
    errors.add(:occurred_on, "ne peut pas être dans le futur") if occurred_on && occurred_on > Date.current
  end
end
