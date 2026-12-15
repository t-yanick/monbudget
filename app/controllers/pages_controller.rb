class PagesController < ApplicationController
  public_pages

  def splash
    @next = logged_in? ? dashboard_path : login_path
    render layout: "auth"
  end
end
