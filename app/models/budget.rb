class Budget < ApplicationRecord
  THRESHOLDS = [80, 100].freeze

  belongs_to :user
  belongs_to :category
  has_many :budget_alerts, dependent: :destroy

  fcfa_attribute :limit_amount

  validates :limit_amount, numericality: { only_integer: true, greater_than: 0,
                                           message: "doit être un nombre entier supérieur à 0" }
  validates :category_id, uniqueness: { scope: :user_id, message: "a déjà un budget" }
  validate :expense_category_of_user

  def spent_in(date)
    user.operations.expenses.where(category_id: category_id).in_month(date).sum(:amount)
  end

  def percent_in(date)
    ((spent_in(date).to_f / limit_amount) * 100).round
  end

  # RG5 : alerte à 80 % puis 100 %, une seule fois par seuil et par mois
  def check_alerts!(date)
    month = date.beginning_of_month
    spent = spent_in(month)
    percent = spent * 100.0 / limit_amount
    messages = []

    THRESHOLDS.each do |threshold|
      next if percent < threshold
      next if budget_alerts.exists?(month: month, threshold: threshold)

      budget_alerts.create!(month: month, threshold: threshold)
      message = alert_message(threshold, spent, month)
      user.notifications.create!(message: message)
      messages << message
    end
    messages
  rescue ActiveRecord::RecordNotUnique
    messages
  end

  private

  def alert_message(threshold, spent, month)
    mois = I18n.l(month, format: :month)
    if threshold >= 100
      "Budget « #{category.name} » dépassé en #{mois} : #{fmt(spent)} dépensés sur #{fmt(limit_amount)}."
    else
      "Attention : 80 % du budget « #{category.name} » atteint en #{mois} (#{fmt(spent)} sur #{fmt(limit_amount)})."
    end
  end

  def fmt(n)
    "#{ActiveSupport::NumberHelper.number_to_delimited(n, delimiter: ' ')} FCFA"
  end

  def expense_category_of_user
    return if category.nil?

    errors.add(:category, "doit être une catégorie de dépense") unless category.expense?
    errors.add(:category, "est invalide") unless category.user_id == user_id
  end
end
