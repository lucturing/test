class Admin::MailController < AdminController
  before_action :require_admin
  layout 'mailer'

  def preview
    obj = if params[:t] == 'invited'
      InvitationMailer.invited(Invitation.new(sender: User.first, email: 'test@test.com'))
    elsif params[:t] == 'invite_reminder'
      InvitationMailer.reminder(Invitation.new(sender: User.first, email: 'test@test.com'))
    elsif params[:t] == 'submit_reminder'
      AccountApplicationMailer.submit_reminder(User.first)
    elsif params[:t] == 'rejected'
      AccountApplicationMailer.rejected(User.first)
    elsif params[:t] == 'approved'
      AccountApplicationMailer.approved(User.first)
    elsif params[:t] == 'card_activated'
      CardMailer.activated(user: User.first, card: Card.new)
    elsif params[:t] == 'welcome_part_two'
      UserMailer.welcome_part_two(user: User.first)
    elsif params[:t] == 'fund_account'
      AccountMailer.fund_account(user: User.first)
    elsif params[:t] == 'remind_to_activate'
      CardMailer.remind_to_activate(user: User.first, card: Card.new)
    elsif params[:t] == 'partner_claimed'
      UserMailer.partner_claimed(user: User.first)
    elsif params[:t] == 'card_frozen'
      CardMailer.frozen(user: User.first, card: Card.new)
    elsif params[:t] == 'card_lost'
      CardMailer.lost(user: User.first, card: Card.new)
    elsif params[:t] == 'card_stolen'
      CardMailer.stolen(user: User.first, card: Card.new)
    elsif params[:t] == 'card_damaged'
      CardMailer.damaged(user: User.first, card: Card.new)
    elsif params[:t] == 'card_unfrozen'
      CardMailer.unfrozen(user: User.first, card: Card.new)
    elsif params[:t] == 'reset_password'
      UserMailer.reset_password(user: User.new(pfm_user: PfmUser.new(email: 'test@test.com'), reset_password_code: rand(100000..999999)))
    else
      OpenStruct.new(body: '')
    end
    render html: obj.body.to_s.html_safe
  end
end