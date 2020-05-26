class MessageMailer < ApplicationMailer
  def message_digest(digest:)
    @user = digest.user
    @digest = digest
    return false unless @user.partner

    mail(
      to: digest.user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: "New message from #{@user.partner.first_name}"
    )
  end
end
