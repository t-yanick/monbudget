class LocksController < ApplicationController
  skip_before_action :check_pin_lock
  skip_before_action :generate_recurring_operations
  layout "auth"
  rate_limit to: 6, within: 5.minutes, only: :update,
             with: -> { reset_session; redirect_to login_path, alert: "Trop d'essais. Reconnectez-vous avec votre mot de passe." }

  def show
    redirect_to dashboard_path unless session[:locked]
  end

  def update
    if current_user.authenticate_pin(params[:pin])
      session[:locked] = false
      session[:last_seen_at] = Time.current.to_i
      redirect_to dashboard_path
    else
      flash.now[:alert] = "Code PIN incorrect."
      render :show, status: :unprocessable_entity
    end
  end
end
