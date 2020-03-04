class MessageMailer < ApplicationMailer
  def message_digest(digest:)
    @user = digest.user
    @digest = digest

    mail(
      to: digest.user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: "You have unread messages"
    )
  end
end
