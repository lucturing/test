class MessageMailer < ApplicationMailer
  def message_digest(digest:)
    @user = digest.user
    @digest = digest
    return false unless @user.partner

    EmailLog.create(
      user: @user,
      email: @user.email,
      mailer_class: 'MessageMailer',
      mailer: 'message_digest'
    )

    mail(
      to: digest.user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: "New message from #{@user.partner.first_name}"
    )
  end
end
