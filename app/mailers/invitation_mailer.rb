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
      mailer: 'invited',
    )
    headers['X-MC-Tags'] = 'invitation-send'
    subject =
      if @sender.pending_partner_first_name.present?
        "#{
          @sender.pending_partner_first_name
        }, I signed us up for Zeta’s Joint Cards!"
      else
        'I signed us up for Zeta’s Joint Cards!'
      end
    mail(
      to: invitation.delivery_email,
      from: "#{@sender.first_name} via Zeta <hello@askzeta.com>",
      subject: subject,
    )
  end

  def reminder(invitation, email)
    @invitation = invitation
    @email = email
    @sender = invitation.sender
    @claim_url = invitation_claim_url(invitation.claim_token)
    headers['X-MC-Tags'] = 'invitation-reminder'
    EmailLog.create(
      user: nil,
      email: invitation.email,
      mailer_class: 'InvitationMailer',
      mailer: 'reminder',
    )

    mail(
      to: email,
      from: 'Team Zeta <hello@askzeta.com',
      subject: "You've got an unclaimed invite for Zeta Joint Cards",
    )
  end

  def early_reminder(invitation)
    @invitation = invitation
    @sender = invitation.sender
    @claim_url = invitation_claim_url(invitation.claim_token)
    headers['X-MC-Tags'] = 'early-invitation-reminder'
    EmailLog.create(
      user: nil,
      email: invitation.email,
      mailer_class: 'InvitationMailer',
      mailer: 'early_reminder',
    )

    mail(
      to: invitation.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: "You've got an unclaimed invite from #{@sender.first_name}",



    )
  end
end
