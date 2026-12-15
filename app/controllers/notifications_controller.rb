class NotificationsController < ApplicationController
  def index
    @notifications = current_user.notifications.limit(50).to_a
    current_user.notifications.unread.update_all(read_at: Time.current)
  end
end
