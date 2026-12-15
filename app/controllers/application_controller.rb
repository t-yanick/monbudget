class ApplicationController < ActionController::Base
  LOCK_AFTER = 10.minutes # ENF6 : code PIN demandé après 10 min d'inactivité

  PERIODS = {
    "month" => "Ce mois",
    "last_month" => "Mois dernier",
    "3months" => "3 derniers mois",
    "year" => "Cette année",
    "all" => "Tout",
    "custom" => "Personnalisée"
  }.freeze

  helper_method :current_user, :logged_in?

  before_action :require_login
  before_action :check_pin_lock
  before_action :generate_recurring_operations

  def self.public_pages(**options)
    skip_before_action :require_login, **options
    skip_before_action :check_pin_lock, **options
    skip_before_action :generate_recurring_operations, **options
  end

  private

  def current_user
    return @current_user if defined?(@current_user)

    @current_user = session[:user_id] && User.find_by(id: session[:user_id])
  end

  def logged_in? = current_user.present?

  def log_in(user)
    reset_session
    session[:user_id] = user.id
    session[:last_seen_at] = Time.current.to_i
  end

  def require_login
    user = current_user
    return if user && !user.blocked?

    reset_session
    respond_to do |format|
      format.html { redirect_to login_path, alert: (user&.blocked? ? "Votre compte est bloqué. Contactez l'administrateur." : nil) }
      format.json { head :unauthorized }
    end
  end

  def check_pin_lock
    return unless current_user&.pin?

    last = session[:last_seen_at].to_i
    session[:locked] = true if last.positive? && Time.current.to_i - last > LOCK_AFTER.to_i
    session[:last_seen_at] = Time.current.to_i

    return unless session[:locked]

    respond_to do |format|
      format.html { redirect_to lock_path }
      format.json { head :locked }
    end
  end

  # EF10 : le "système" génère les opérations récurrentes dues
  def generate_recurring_operations
    RecurringOperation.generate_due_for(current_user) if current_user
  end

  def require_admin
    redirect_to dashboard_path, alert: "Accès réservé à l'administrateur." unless current_user&.admin?
  end

  def period_range(period, from: nil, to: nil)
    today = Date.current
    case period
    when "month" then today.beginning_of_month..today.end_of_month
    when "last_month" then (today << 1).beginning_of_month..(today << 1).end_of_month
    when "3months" then (today << 2).beginning_of_month..today.end_of_month
    when "year" then today.beginning_of_year..today.end_of_year
    when "custom"
      start = parse_date(from) || today.beginning_of_month
      finish = parse_date(to) || today
      start..finish
    end
  end

  def parse_date(value)
    Date.iso8601(value.to_s)
  rescue ArgumentError
    nil
  end

  def flash_alerts(messages)
    flash[:alerts] = messages if messages.present?
  end
end
