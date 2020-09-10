class Admin::MailController < AdminController
  before_action :require_admin
  layout 'mailer', except: :index

  def index; end

  def preview
    obj =
      if params[:t] == 'invited'
        InvitationMailer.invited(
          Invitation.new(sender: User.first, email: 'test@test.com')
        )
      elsif params[:t] == 'invite_reminder'
        InvitationMailer.reminder(
          Invitation.new(sender: User.first, email: 'test@test.com')
        )
      elsif params[:t] == 'submit_reminder'
        AccountApplicationMailer.reminder(User.first)
      elsif params[:t] == 'rejected'
        AccountApplicationMailer.rejected(User.first)
      elsif params[:t] == 'equifax_rejected'
        AccountApplicationMailer.equifax_rejected(User.first)
      elsif params[:t] == 'approved'
        AccountApplicationMailer.approved(User.first)
      elsif params[:t] == 'general_decline'
        AccountApplicationMailer.general_decline(User.first)
      elsif params[:t] == 'card_activated'
        CardMailer.activated(user: User.first, card: Card.new)
      elsif params[:t] == 'welcome_part_two'
        UserMailer.welcome_part_two(user: User.first)
      elsif params[:t] == 'fund_account'
        AccountMailer.fund_account(user: User.first)
      elsif params[:t] == 'monthly_statement'
        AccountMailer.monthly_statement(
          user: User.first,
          statement:
            Statement.new(date: Date.today, url: 'https://www.askzeta.com')
        )
      elsif params[:t] == 'use_card_reminder'
        CardMailer.use_card_reminder(user: User.first)
      elsif params[:t] == 'remind_to_activate'
        CardMailer.remind_to_activate(user: User.first, card: Card.new)
      elsif params[:t] == 'partner_claimed'
        UserMailer.partner_claimed(user: User.first)
      elsif params[:t] == 'card_frozen'
        CardMailer.frozen(user: User.first, card: Card.new)
      elsif params[:t] == 'card_lost'
        CardMailer.lost(user: User.first, card: Card.new)
      elsif params[:t] == 'card_replace'
        CardMailer.replace(user: User.first, card: Card.new)
      elsif params[:t] == 'card_sent'
        CardMailer.sent(user: User.first)
      elsif params[:t] == 'card_stolen'
        CardMailer.stolen(user: User.first, card: Card.new)
      elsif params[:t] == 'card_damaged'
        CardMailer.damaged(user: User.first, card: Card.new)
      elsif params[:t] == 'card_unfrozen'
        CardMailer.unfrozen(user: User.first, card: Card.new)
      elsif params[:t] == 'reset_password'
        UserMailer.reset_password(
          user:
            User.new(
              pfm_user: PfmUser.new(email: 'test@test.com'),
              reset_password_code: rand(100_000..999_999)
            )
        )
      elsif params[:t] == 'profile_changed'
        UserMailer.profile_changed(
          user: User.first, fields: %w[password email address phone_number]
        )
      elsif params[:t] == 'verify'
        UserMailer.verify(user: User.first)
      elsif params[:t] == 'new_admin_message'
        MessageMailer.admin_comment_created(
          user: User.first, comment: Comment.new(body: 'Hi there')
        )
      elsif params[:t] == 'new_message_digest'
        digest =
          OpenStruct.new(
            user: User.first,
            comments: [
              Comment.new(body: 'hey there', created_at: 20.minutes.ago),
              Comment.new(body: 'you have new', created_at: 5.minutes.ago),
              Comment.new(
                body: 'messages from your partner', created_at: 20.seconds.ago
              )
            ]
          )
        MessageMailer.message_digest(digest: digest)
      elsif params[:t] == 'direct_deposit'
        AccountMailer.direct_deposit(
          user: User.first, account: nil, no_attachment: true
        )
      else
        OpenStruct.new(body: '')
      end
    if params[:t].in?(%w[remind_to_activate use_card_reminder])
      render html:
               "<body>#{obj.body.to_s.gsub("\n", '<br />')}</body>".html_safe
    else
      render html: obj.body.to_s.html_safe
    end
  end
end
