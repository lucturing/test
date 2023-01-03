class AdminController < ApplicationController
  before_action :require_admin

  # before_action :log_admin_activity

  layout 'application'

  def require_admin
    return redirect_to new_admin_session_path unless current_admin
  end

  def index; end

  def unilinks
    @links = {
      'Chat' => '/chat',
      'Goals' => '/goals',
      'Overview' => '/overview',
      'Settings' => '/settings',
      'Card Activation (QR Link)' => '/activate'
    }
  end

  private

  def log_admin_activity
    AdminLog.create(
      admin_id: current_admin&.id,
      browser: request.env['HTTP_USER_AGENT'],
      ip_address: request.env['REMOTE_ADDR'],
      controller: controller_name,
      action: action_name,
      params: params.except('action', 'controller')
    )
  end
end
