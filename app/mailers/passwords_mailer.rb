class PasswordsMailer < ApplicationMailer
  def reset(user, token)
    @user = user
    @url = edit_password_url(token)
    mail to: user.email, subject: "MonBudget : réinitialiser votre mot de passe"
  end
end
