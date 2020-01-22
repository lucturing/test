class Admin::InvitationsController < AdminController
  before_action :require_admin

  def index
    @unclaimed = Invitation.unclaimed.order(created_at: :desc).includes(:sender)
  end
end