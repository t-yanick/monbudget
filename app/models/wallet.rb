class Wallet < ApplicationRecord
  KINDS = { "cash" => "Espèces", "mobile_money" => "Mobile Money", "bank" => "Banque" }.freeze
  ICONS = { "cash" => "💵", "mobile_money" => "📲", "bank" => "🏦" }.freeze
  DEFAULTS = [
    { name: "Espèces", kind: "cash" },
    { name: "Orange Money", kind: "mobile_money" },
    { name: "MTN MoMo", kind: "mobile_money" },
    { name: "Banque", kind: "bank" }
  ].freeze

  belongs_to :user
  has_many :operations, dependent: :restrict_with_error
  has_many :outgoing_transfers, class_name: "Transfer", foreign_key: :from_wallet_id, dependent: :restrict_with_error
  has_many :incoming_transfers, class_name: "Transfer", foreign_key: :to_wallet_id, dependent: :restrict_with_error

  normalizes :name, with: ->(n) { n.strip }
  validates :name, presence: true, length: { maximum: 40 }, uniqueness: { scope: :user_id, case_sensitive: false }
  validates :kind, inclusion: { in: KINDS.keys }

  def icon = ICONS[kind]
  def kind_label = KINDS[kind]
  def label = "#{icon} #{name}"

  # EF15 : solde propre au portefeuille
  def balance
    sums = operations.group(:kind).sum(:amount)
    sums.fetch("income", 0) - sums.fetch("expense", 0) +
      incoming_transfers.sum(:amount) - outgoing_transfers.sum(:amount)
  end
end
