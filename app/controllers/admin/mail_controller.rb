class Admin::MailController < AdminController
  before_action :require_admin
  layout 'mailer'

  def preview
    if params[:t] == 'invited'
      render html: InvitationMailer.invited(Invitation.new(sender: User.first, email: 'test@test.com')).body.to_s.html_safe
    elsif params[:t] == 'invite_reminder'
      render html: InvitationMailer.reminder(Invitation.new(sender: User.first, email: 'test@test.com')).body.to_s.html_safe
    elsif params[:t] == 'submit_reminder'
      render html: AccountApplicationMailer.submit_reminder(User.first).body.to_s.html_safe
    elsif params[:t] == 'rejected'
      render html: AccountApplicationMailer.rejected(User.first).body.to_s.html_safe
    elsif params[:t] == 'approved'
      render html: AccountApplicationMailer.approved(User.first).body.to_s.html_safe
    else
      render html: ''
    end
  end
end