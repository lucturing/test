class Admin::UsersController < AdminController
  before_action :require_admin

  def index
    @users = User.order(id: :desc).paginate(page: params[:page] || 1, per_page: 50)
  end

  def show
    @user = User.where(id: params[:id]).includes(:pfm_user, :accounts).first
    return redirect_to admin_users_path, alert: "That user could not be found" unless @user
  end
end