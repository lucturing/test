class Admin::UsersController < AdminController
  before_action :require_admin

  def index
    @users =
      User.order(id: :desc).paginate(page: params[:page] || 1, per_page: 200)
  end

  def show
    @user = User.where(id: params[:id]).includes(:pfm_user, :accounts).first
    unless @user
      return redirect_to admin_users_path, alert: 'That user could not be found'
    end
  end
end
