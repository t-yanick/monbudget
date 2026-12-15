class RegistrationsController < ApplicationController
  public_pages
  layout "auth"

  def new
    @user = User.new
  end

  def create
    @user = User.new(params.require(:user).permit(:name, :email, :phone, :password, :password_confirmation))
    if @user.save
      log_in(@user)
      redirect_to dashboard_path, notice: "Bienvenue #{@user.first_name} ! Enregistrez votre première opération avec le bouton +."
    else
      render :new, status: :unprocessable_entity
    end
  end
end
