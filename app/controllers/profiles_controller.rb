class ProfilesController < ApplicationController
  def show
    @user = current_user
  end

  def edit
    @user = current_user
  end

  def update
    @user = current_user
    if @user.update(params.require(:user).permit(:name, :email, :phone))
      redirect_to profile_path, notice: "Profil mis à jour."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def password
    @user = current_user
    unless @user.authenticate(params[:current_password])
      return redirect_to profile_path, alert: "Mot de passe actuel incorrect."
    end

    if params[:password].present? && @user.update(password: params[:password], password_confirmation: params[:password_confirmation])
      redirect_to profile_path, notice: "Mot de passe modifié."
    else
      msg = @user.errors[:password].first || @user.errors.full_messages.first || User::PASSWORD_MESSAGE
      redirect_to profile_path, alert: "Mot de passe : #{msg}"
    end
  end

  # ENF6 : code PIN à 4 chiffres
  def pin
    @user = current_user
    if params[:pin] != params[:pin_confirmation]
      redirect_to profile_path, alert: "Les deux codes PIN ne correspondent pas."
    elsif params[:pin].to_s.match?(/\A\d{4}\z/)
      @user.update!(pin: params[:pin])
      redirect_to profile_path, notice: "Code PIN activé. Il sera demandé après #{ApplicationController::LOCK_AFTER.in_minutes.to_i} min d'inactivité."
    else
      redirect_to profile_path, alert: "Le code PIN doit contenir exactement 4 chiffres."
    end
  end

  def remove_pin
    current_user.remove_pin!
    redirect_to profile_path, notice: "Code PIN désactivé.", status: :see_other
  end
end
