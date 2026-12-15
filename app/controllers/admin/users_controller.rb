module Admin
  class UsersController < BaseController
    def index
      @q = params[:q].to_s.strip
      @users = User.order(created_at: :desc)
      if @q.present?
        like = "%#{ActiveRecord::Base.sanitize_sql_like(@q)}%"
        @users = @users.where("name ILIKE :q OR email ILIKE :q OR phone ILIKE :q", q: like)
      end
      @users = @users.limit(200)
      @stats = { total: User.count, blocked: User.where(blocked: true).count,
                 new_month: User.where(created_at: Date.current.beginning_of_month..).count }
    end

    def toggle_block
      user = User.find(params[:id])
      if user == current_user
        redirect_to admin_users_path, alert: "Vous ne pouvez pas bloquer votre propre compte."
      else
        user.update_column(:blocked, !user.blocked)
        redirect_to admin_users_path, notice: "Compte de #{user.name} #{user.blocked ? 'bloqué' : 'débloqué'}."
      end
    end

    # Assistance : lien de réinitialisation à transmettre à l'utilisateur
    def reset_link
      user = User.find(params[:id])
      @user = user
      @link = edit_password_url(user.generate_token_for(:password_reset))
    end
  end
end
