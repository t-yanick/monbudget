class SavingsGoal < ApplicationRecord
  belongs_to :user

  fcfa_attribute :target_amount, :saved_amount

  validates :name, presence: true, length: { maximum: 60 }
  validates :target_amount, numericality: { only_integer: true, greater_than: 0,
                                            message: "doit être un nombre entier supérieur à 0" }
  validates :saved_amount, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  def percent = [(saved_amount * 100.0 / target_amount).round, 100].min
  def remaining = [target_amount - saved_amount, 0].max
  def reached? = saved_amount >= target_amount

  # Montant à mettre de côté chaque mois pour tenir la date
  def monthly_needed
    return nil if target_date.blank? || reached?

    months = ((target_date.year * 12 + target_date.month) - (Date.current.year * 12 + Date.current.month))
    months = 1 if months < 1
    (remaining / months.to_f).ceil
  end
end
