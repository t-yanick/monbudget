class RecurringOperation < ApplicationRecord
  FREQUENCIES = { "monthly" => "Chaque mois", "weekly" => "Chaque semaine" }.freeze

  belongs_to :user
  belongs_to :category
  belongs_to :wallet, optional: true
  has_many :operations, dependent: :nullify

  fcfa_attribute :amount

  validates :kind, inclusion: { in: Operation::KINDS.keys }
  validates :amount, numericality: { only_integer: true, greater_than: 0,
                                     message: "doit être un nombre entier supérieur à 0" }
  validates :frequency, inclusion: { in: FREQUENCIES.keys }
  validates :next_on, presence: true
  validate :category_matches_kind

  # Jour d'ancrage (ex. le 31) : conservé même quand un mois plus court l'a ramené au 28/30
  before_save { self.anchor_day = next_on.day if will_save_change_to_next_on? }

  scope :active, -> { where(active: true) }

  def frequency_label = FREQUENCIES[frequency]
  def title = note.presence || category.name

  # EF10 : le système crée les opérations arrivées à échéance
  def self.generate_due_for(user, today: Date.current)
    created = []
    user.recurring_operations.active.where(next_on: ..today).each do |rec|
      created.concat(rec.generate_due!(today))
    end
    created
  end

  def generate_due!(today = Date.current)
    created = []
    transaction do
      lock!
      guard = 0
      while active? && next_on <= today && guard < 120
        op = user.operations.create!(
          kind: kind, amount: amount, category: category, wallet: wallet,
          note: note, occurred_on: next_on, recurring_operation: self
        )
        op.check_budget_alerts
        created << op
        self.next_on = following_date
        guard += 1
      end
      update_columns(next_on: next_on, updated_at: Time.current) if created.any?
    end
    created
  end

  def following_date
    if frequency == "weekly"
      next_on + 7
    else
      d = next_on.next_month
      day = [anchor_day || next_on.day, d.end_of_month.day].min
      d.change(day: day)
    end
  end

  private

  def category_matches_kind
    return if category.nil?

    errors.add(:category, "ne correspond pas au type d'opération") if category.kind != kind
    errors.add(:category, "est invalide") if category.user_id != user_id
  end
end
