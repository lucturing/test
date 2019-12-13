class Admin::UsersController < AdminController
  before_action :require_admin

  def index
    @users = User.all.paginate(page: params[:page] || 1, per_page: 50)
  end
end