class Admin::CounterpartiesController < AdminController
  before_action :require_admin

  def index
    @user = User.find_by(id: params[:user_id])
    unless @user
      return redirect_to admin_users_path, alert: 'That user could not be found'
    end
    @counterparties = @user.counterparties.visible
  end

  def show
    @cp = Counterparty.find(params[:id])
  end
end
