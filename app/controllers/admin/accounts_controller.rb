class Admin::AccountsController < AdminController
  before_action :require_admin

  def show
    @account = Account.where(id: params[:id]).includes(:cards).first
    unless @account
      return(
        redirect_to admin_users_path, alert: 'That account could not be found'
      )
    end
  end
end
