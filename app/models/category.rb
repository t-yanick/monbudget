class Category < ApplicationRecord
  KINDS = { "expense" => "Dépense", "income" => "Revenu" }.freeze

  # EF5 : liste fournie à l'inscription (modifiable par l'administrateur)
  DEFAULTS = [
    { name: "Alimentation",  kind: "expense", icon: "🛒" },
    { name: "Transport",     kind: "expense", icon: "🚌" },
    { name: "Logement",      kind: "expense", icon: "🏠" },
    { name: "Santé",         kind: "expense", icon: "💊" },
    { name: "Communication", kind: "expense", icon: "📱" },
    { name: "Loisirs",       kind: "expense", icon: "🎭" },
    { name: "Éducation",     kind: "expense", icon: "🎓" },
    { name: "Autres",        kind: "expense", icon: "💳" },
    { name: "Salaire",       kind: "income",  icon: "💼" },
    { name: "Vente",         kind: "income",  icon: "🏷️" },
    { name: "Cadeau",        kind: "income",  icon: "🎁" },
    { name: "Bourse",        kind: "income",  icon: "🎓" },
    { name: "Autres revenus", kind: "income", icon: "💰" }
  ].freeze

  ICONS = %w[🛒 🍽️ 🚌 🚕 🏠 💡 💧 💊 📱 🌐 🎭 🎓 👕 🛍️ 💇 ⛪ 🎁 👶 🐾 🔧 ✈️ 💳 💼 🏷️ 💰 📈 🏦].freeze

  belongs_to :user, optional: true
  has_many :operations, dependent: :restrict_with_error
  has_many :recurring_operations, dependent: :restrict_with_error
  has_many :budgets, dependent: :destroy

  normalizes :name, with: ->(n) { n.strip }

  validates :name, presence: true, length: { maximum: 40 },
                   uniqueness: { scope: [:user_id, :kind], case_sensitive: false }
  validates :kind, inclusion: { in: KINDS.keys }
  validates :icon, presence: true

  scope :defaults, -> { where(user_id: nil).order(:kind, :position, :name) }
  scope :expense, -> { where(kind: "expense") }
  scope :income, -> { where(kind: "income") }

  def self.template_rows
    rows = defaults.map { |c| { name: c.name, kind: c.kind, icon: c.icon, position: c.position } }
    rows.presence || DEFAULTS.each_with_index.map { |c, i| c.merge(position: i) }
  end

  def expense? = kind == "expense"
  def income? = kind == "income"
  def kind_label = KINDS[kind]
  def label = "#{icon} #{name}"

  # RG6 : réaffecter les opérations avant suppression
  def reassign_to!(target)
    transaction do
      operations.update_all(category_id: target.id)
      recurring_operations.update_all(category_id: target.id)
      budgets.destroy_all
      destroy!
    end
  end
end
