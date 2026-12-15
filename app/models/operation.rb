class Operation < ApplicationRecord
  KINDS = { "expense" => "Dépense", "income" => "Revenu" }.freeze

  belongs_to :user
  belongs_to :category, optional: true
  belongs_to :wallet, optional: true
  belongs_to :recurring_operation, optional: true

  fcfa_attribute :amount
  normalizes :note, with: ->(n) { n.strip.presence }

  validates :kind, inclusion: { in: KINDS.keys }
  # RG1 : entier strictement positif
  validates :amount, numericality: { only_integer: true, greater_than: 0,
                                     message: "doit être un nombre entier supérieur à 0" }
  # RG2 : une seule catégorie, obligatoire
  validates :category, presence: { message: "est obligatoire : choisissez-en une" }
  validates :occurred_on, presence: true
  validates :note, length: { maximum: 140 }
  validate :date_not_in_future
  validate :category_matches_kind
  validate :belongs_to_same_user

  scope :expenses, -> { where(kind: "expense") }
  scope :incomes, -> { where(kind: "income") }
  scope :in_month, ->(date) { where(occurred_on: date.beginning_of_month..date.end_of_month) }
  scope :recent_first, -> { order(occurred_on: :desc, created_at: :desc) }

  def expense? = kind == "expense"
  def income? = kind == "income"
  def kind_label = KINDS[kind]
  def signed_amount = income? ? amount : -amount
  def title = note.presence || category&.name

  # EF11 : vérifie les plafonds après un ajout / une modification
  def check_budget_alerts
    return [] unless expense? && category

    budget = user.budgets.find_by(category_id: category_id)
    budget ? budget.check_alerts!(occurred_on) : []
  end

  private

  # RG4 : pas de date dans le futur
  def date_not_in_future
    return if occurred_on.blank?

    errors.add(:occurred_on, "ne peut pas être dans le futur") if occurred_on > Date.current
  end

  def category_matches_kind
    return if category.blank? || kind.blank?

    errors.add(:category, "ne correspond pas au type d'opération") if category.kind != kind
  end

  # RG7 : on ne peut utiliser que ses propres catégories / portefeuilles
  def belongs_to_same_user
    errors.add(:category, "est invalide") if category && category.user_id != user_id
    errors.add(:wallet, "est invalide") if wallet && wallet.user_id != user_id
  end
end
