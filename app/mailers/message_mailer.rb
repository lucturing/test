class MessageMailer < ApplicationMailer
  include RouteHelper

  def message_digest(digest:)
    @user = digest.user
    @digest = digest
    @cta_url = messages_url

    EmailLog.create(
      user: @user,
      email: @user.email,
      mailer_class: 'MessageMailer',
      mailer: 'message_digest'
    )
    headers['X-MC-Tags'] = 'message-digest'
    mail(
      to: digest.user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: "New message from #{@user.partner&.first_name || 'your partner'}"
    )
  end

  def admin_comment_created(comment:, user:, digest:)
    @user = user
    @digest = digest
    @comment = comment
    @cta_url = messages_url

    return false unless user && comment
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'MessageMailer',
      mailer: 'admin_comment_created'
    )
    headers['X-MC-Tags'] = 'message-from-admin'
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <vip@askzeta.com>',
      subject: 'New message from Zeta'
    )
  end
end
