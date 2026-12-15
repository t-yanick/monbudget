class SessionsController < ApplicationController
  public_pages only: %i[new create destroy]
  rate_limit to: 10, within: 3.minutes, only: :create,
             with: -> { redirect_to login_path, alert: "Trop de tentatives. Réessayez dans quelques minutes." }

  layout "auth"

  def new
    redirect_to dashboard_path if logged_in?
  end

  def create
    user = User.find_by_identifier(params[:identifier])
    if user&.authenticate(params[:password])
      if user.blocked?
        flash.now[:alert] = "Votre compte est bloqué. Contactez l'administrateur."
        render :new, status: :unprocessable_entity
      else
        log_in(user)
        redirect_to(user.admin? && user.operations.none? ? admin_root_path : dashboard_path)
      end
    else
      flash.now[:alert] = "Email / téléphone ou mot de passe incorrect."
      @identifier = params[:identifier]
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    reset_session
    redirect_to login_path, notice: "Vous êtes déconnecté."
  end
end
