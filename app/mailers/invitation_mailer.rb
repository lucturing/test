class InvitationMailer < ApplicationMailer
  def invited(invitation)
    @invitation = invitation
    @sender = invitation.sender

    mail(
      to: (ENV['SERVER_ENV'] == 'production' ? @invitation.email : "test+#{ENV['SERVER_ENV'].downcase}@askzeta.com"),
      from: "#{@sender.first_name} via Zeta <no-reply@askzeta.com>",
      subject: "#{@sender.pending_partner_first_name}, I've opened a Zeta Shared Account for us."
    )
  end

  def reminder(invitation)
    @invitation = invitation
    @sender = invitation.sender

    mail(
      to: (ENV['SERVER_ENV'] == 'production' ? @invitation.email : "test+#{ENV['SERVER_ENV'].downcase}@askzeta.com"),
      from: "no-reply@askzeta.com",
      subject: "Reminder - you have a pending invitation from #{@sender.first_name} to join Zeta"
    )
  end
end
