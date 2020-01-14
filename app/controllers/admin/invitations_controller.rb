class Admin::InvitationsController < AdminController
  before_action :require_admin

  def index
    @unclaimed = Invitation.unclaimed.includes(:sender)
  end
end