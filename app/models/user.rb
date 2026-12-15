class User < ApplicationRecord
  PASSWORD_MESSAGE = "8 caractères minimum, avec lettres et chiffres".freeze

  has_secure_password
  generates_token_for :password_reset, expires_in: 30.minutes do
    password_salt&.last(10)
  end

  # L'ordre compte : on supprime d'abord ce qui dépend des catégories / portefeuilles
  has_many :operations, dependent: :delete_all
  has_many :recurring_operations, -> { order(:next_on) }, dependent: :delete_all
  has_many :transfers, dependent: :delete_all
  has_many :budgets, dependent: :destroy
  has_many :notifications, -> { order(created_at: :desc) }, dependent: :delete_all
  has_many :savings_goals, -> { order(:created_at) }, dependent: :delete_all
  has_many :categories, -> { order(:position, :name) }, dependent: :delete_all
  has_many :wallets, -> { order(:id) }, dependent: :delete_all

  attr_accessor :pin

  normalizes :email, with: ->(e) { e.strip.downcase.presence }
  normalizes :phone, with: ->(p) { p.gsub(/[^\d+]/, "").presence }
  normalizes :name, with: ->(n) { n.strip }

  validates :name, presence: true, length: { maximum: 80 }
  validates :email, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_nil: true
  validates :phone, uniqueness: true, format: { with: /\A\+?\d{8,15}\z/, message: "n'est pas un numéro valide" }, allow_nil: true
  validate :email_or_phone_present
  validate :password_strength, if: -> { password.present? }
  validates :pin, format: { with: /\A\d{4}\z/, message: "doit contenir exactement 4 chiffres" }, allow_blank: true

  before_save :digest_pin, if: -> { pin.present? }
  after_create :setup_defaults

  # Connexion par email OU numéro de téléphone (EF1)
  def self.find_by_identifier(identifier)
    value = identifier.to_s.strip
    return nil if value.blank?

    if value.include?("@")
      find_by(email: value.downcase)
    else
      find_by(phone: value.gsub(/[^\d+]/, ""))
    end
  end

  def first_name = name.to_s.split.first
  def initial = name.to_s.strip[0]&.upcase || "U"
  def pin? = pin_digest.present?

  def authenticate_pin(value)
    pin? && BCrypt::Password.new(pin_digest).is_password?(value.to_s)
  end

  def remove_pin!
    update_column(:pin_digest, nil)
  end

  # RG3 : solde = somme des revenus - somme des dépenses
  def balance
    sums = operations.group(:kind).sum(:amount)
    sums.fetch("income", 0) - sums.fetch("expense", 0)
  end

  def month_totals(date = Date.current)
    sums = operations.in_month(date).group(:kind).sum(:amount)
    { income: sums.fetch("income", 0), expense: sums.fetch("expense", 0) }
  end

  def unread_notifications_count
    notifications.where(read_at: nil).count
  end

  def default_wallet
    wallets.first
  end

  private

  def email_or_phone_present
    errors.add(:email, "ou téléphone : renseignez au moins l'un des deux") if email.blank? && phone.blank?
  end

  def password_strength
    unless password.length >= 8 && password.match?(/[A-Za-z]/) && password.match?(/\d/)
      errors.add(:password, PASSWORD_MESSAGE)
    end
  end

  def digest_pin
    self.pin_digest = BCrypt::Password.create(pin)
    self.pin = nil
  end

  # EF5 : catégories par défaut copiées à l'inscription + portefeuilles de base
  def setup_defaults
    Category.template_rows.each do |row|
      categories.create!(row)
    end
    Wallet::DEFAULTS.each { |w| wallets.create!(w) }
  end
end
