class Admin::AccountsController < AdminController
  before_action :require_admin

  def show
    @account = Account.where(id: params[:id]).includes(:cards, user: :pfm_user).first
    return redirect_to admin_users_path, alert: "That account could not be found" unless @account
  end
end