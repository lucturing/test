class Admin::DecryptionLogsController < AdminController
  before_action :require_admin

  def index
    base = DecryptionLog.all.order(created_at: :desc)
    @decryption_logs = if params[:filter] == 'all' || params[:filter] == nil
      base
    elsif params[:filter] == 'unauthorized'
      base.unauthorized
    elsif params[:filter] == 'authorized'
      base.authorized
    end.paginate(page: params[:page] || 1, per_page: 250)
  end
end