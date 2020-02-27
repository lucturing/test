class MessageMailer < ApplicationMailer
  def message_digest(digest:)
    @user = digest.user
    @digest = digest

    mail(
      to: digest.user.email,
      from: 'no-reply@askzeta.com',
      subject: "You have unread messages"
    )
  end
end
