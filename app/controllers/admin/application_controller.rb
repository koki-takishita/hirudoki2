class Admin::ApplicationController < ApplicationController
  layout "admin"

  skip_before_action :require_login
  before_action :require_admin_login
  helper_method :current_admin

  private

  def current_admin
    return @current_admin if defined?(@current_admin)

    @current_admin = Admin.find_by(id: session[:admin_id])
  end

  def require_admin_login
    redirect_to new_admin_session_path, alert: "ログインしてください" if current_admin.nil?
  end
end
