class InvitationMailer < ApplicationMailer
  include RouteHelper

  def invited(invitation)
    @invitation = invitation
    @sender = invitation.sender
    @claim_url = invitation.claim_url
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
        }, I signed us up for Zeta's Joint Accounts!"
      else
        "I signed us up for Zeta's Joint Accounts!"
      end
    mail(
      to: invitation.email,
      from: "#{@sender.first_name} via Zeta <hello@askzeta.com>",
      subject: subject
    )
  end

  def additional_owner_revoked(user, invitation)
    @user = user
    @invitation = invitation

    if @user&.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'InvitationMailer',
        mailer: 'additional_owner_revoked'
      )
    end
    headers['X-MC-Tags'] = 'invitation-revoked'
    subject = 'A member invite was revoked on your account'

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end

  def additional_account_closed_notifier(invitation)
    @invitation = invitation

    if @invitation&.existing_user
      EmailLog.create(
        user: invitation.existing_user,
        email: invitation.email,
        mailer_class: 'InvitationMailer',
        mailer: 'account_closed_notifier'
      )
    end
    headers['X-MC-Tags'] = 'invitation-revoked'
    subject = "An update on joining #{invitation.account.team.name}"

    mail(
      to: invitation.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end

  def additional_owner_notifier(user, invitation)
    @user = user
    @invitation = invitation
    @cta_url = manage_account_url(invitation.account_id)
    if @user&.persisted?
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'InvitationMailer',
        mailer: 'additional_owner_notifier'
      )
    end
    headers['X-MC-Tags'] = 'invitation-notified'
    subject = 'New member invited to your Zeta Account'

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end

  def additional_owner_invited(invitation)
    @invitation = invitation
    @sender = invitation.sender
    @claim_url = invitation.claim_url
    if invitation.existing_user&.persisted?
      EmailLog.create(
        user: invitation.existing_user,
        email: invitation.email,
        mailer_class: 'InvitationMailer',
        mailer: 'additional_owner_invited'
      )
    end
    headers['X-MC-Tags'] = 'invitation-send'
    subject = "You've been invited to a Zeta Account"

    mail(
      to: invitation.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end

  def additional_owner_invited_reminder(invitation)
    @invitation = invitation
    @sender = invitation.sender
    @claim_url = invitation.claim_url
    if invitation.existing_user&.persisted?
      EmailLog.create(
        user: invitation.existing_user,
        email: invitation.email,
        mailer_class: 'InvitationMailer',
        mailer: 'additional_owner_invited_reminder'
      )
    end
    headers['X-MC-Tags'] = 'invitation-send'
    subject = 'Your Zeta Account invitation expires soon'

    mail(
      to: invitation.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end

  def reminder(invitation, email)
    @invitation = invitation
    @email = email
    @sender = invitation.sender
    @claim_url = invitation.claim_url
    headers['X-MC-Tags'] = 'invitation-reminder'
    EmailLog.create(
      user: nil,
      email: invitation.email,
      mailer_class: 'InvitationMailer',
      mailer: 'reminder'
    )

    mail(
      to: email,
      from: 'Team Zeta <hello@askzeta.com>',
      subject: "You've got an unclaimed invite for Zeta Joint Accounts"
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
      mailer: 'early_reminder'
    )

    mail(
      to: invitation.email,
      from: '<hello@askzeta.com>',
      subject: "You've got an unclaimed invite from #{@sender.first_name}"
    )
  end
end
