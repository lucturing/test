class InvitationMailer < ApplicationMailer
  def invited(invitation)
    @invitation = invitation
    @sender = invitation.sender

    mail(
      to: (ENV['SERVER_ENV'] == 'production' || team_member? ? @invitation.email : "test+#{ENV['SERVER_ENV'].downcase}@askzeta.com"),
      from: "no-reply@askzeta.com",
      subject: "#{@sender.first_name} is inviting you to join Zeta"
    )
  end

  def reminder(invitation)
    @invitation = invitation
    @sender = invitation.sender

    mail(
      to: (ENV['SERVER_ENV'] == 'production' || team_member? ? @invitation.email : "test+#{ENV['SERVER_ENV'].downcase}@askzeta.com"),
      from: "no-reply@askzeta.com",
      subject: "Reminder - you have a pending invitation from #{@sender.first_name} to join Zeta"
    )
  end
end
