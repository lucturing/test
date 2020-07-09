class Admin::RecurringTransfersController < AdminController
  before_action :require_admin

  def index
    @user = User.find_by(id: params[:user_id])
    unless @user
      return redirect_to admin_users_path, alert: 'That user could not be found'
    end
    @recurring = @user.recurring_transfers
  end

  def show
    @recurring = RecurringTransfer.find(params[:id])
  end
end
