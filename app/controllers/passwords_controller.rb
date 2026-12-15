class PasswordsController < ApplicationController
  public_pages
  layout "auth"
  rate_limit to: 5, within: 10.minutes, only: :create,
             with: -> { redirect_to new_password_path, alert: "Trop de demandes. Réessayez plus tard." }

  before_action :set_user_by_token, only: %i[edit update]

  def new; end

  def create
    user = User.find_by_identifier(params[:identifier])
    if user&.email.present? && !user.blocked?
      token = user.generate_token_for(:password_reset)
      PasswordsMailer.reset(user, token).deliver_now
      if Rails.env.development?
        flash[:dev_link] = edit_password_url(token)
      end
    end
    redirect_to login_path, notice: "Si un compte existe avec cet identifiant, un lien de réinitialisation a été envoyé par email. " \
                                    "Compte créé avec un numéro de téléphone ? Contactez l'administrateur."
  end

  def edit; end

  def update
    if params[:password].blank?
      @error = "Saisissez un nouveau mot de passe."
      return render :edit, status: :unprocessable_entity
    end

    if @user.update(password: params[:password], password_confirmation: params[:password_confirmation])
      redirect_to login_path, notice: "Mot de passe modifié. Vous pouvez vous connecter."
    else
      @error = @user.errors.full_messages.to_sentence
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def set_user_by_token
    @user = User.find_by_token_for(:password_reset, params[:token])
    redirect_to new_password_path, alert: "Lien invalide ou expiré. Refaites une demande." unless @user
  end
end
