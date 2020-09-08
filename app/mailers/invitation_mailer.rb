class InvitationMailer < ApplicationMailer
  include RouteHelper

  def invited(invitation)
    @invitation = invitation
    @sender = invitation.sender
    @claim_url = invitation_claim_url(invitation.claim_token)
    EmailLog.create(
      user: nil,
      email: invitation.email,
      mailer_class: 'InvitationMailer',
      mailer: 'invited'
    )
    headers['X-MC-Tags'] = 'invitation-send'
    subject =
      if @sender.pending_partner_first_name.present?
        "#{
          @sender.pending_partner_first_name
        }, I've opened a Zeta Shared Account for us."
      else
        "I've opened a Zeta Shared Account for us."
      end
    mail(
      to: invitation.delivery_email,
      from: "#{@sender.first_name} via Zeta <no-reply@askzeta.com>",
      subject: subject
    )
  end

  def reminder(invitation)
    @invitation = invitation
    @sender = invitation.sender
    headers['X-MC-Tags'] = 'invitation-reminder'
    EmailLog.create(
      user: nil,
      email: invitation.email,
      mailer_class: 'InvitationMailer',
      mailer: 'reminder'
    )

    mail(
      to:
        (
          if ENV['SERVER_ENV'] == 'production'
            @invitation.email
          else
            "test+#{ENV['SERVER_ENV'].downcase}@askzeta.com"
          end
        ),
      from: 'no-reply@askzeta.com',
      subject: "Don't leave #{@sender.first_name} hanging."
    )
  end
end
