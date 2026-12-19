class Admin::SessionsController < Admin::ApplicationController
  skip_before_action :require_admin_login, only: %i[new create]

  def new; end

  def create
    admin = Admin.authenticate_by(email: params[:email], password: params[:password])
    if admin
      reset_session
      session[:admin_id] = admin.id
      redirect_to admin_root_path, notice: "ログインしました"
    else
      flash.now[:alert] = "メールアドレスまたはパスワードが違います"
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    reset_session
    redirect_to new_admin_session_path, notice: "ログアウトしました", status: :see_other
  end
end
