class ReferralMailer < ApplicationMailer
  include RouteHelper

  def converted(recipient:, log:)
    return false unless log.referral_link.owner_id == recipient.id
    return false unless log.referral_offer.code == ReferralOffer::DEFAULT

    @recipient = recipient
    @referred_users = log.referred_account.users.map(&:first_name).to_sentence
    @cta_url = deeplink_to_app('/overview')

    headers['X-MC-Tags'] = 'referral-converted'
    if recipient.is_a?(User) && recipient.persisted?
      EmailLog.create(
        user: recipient,
        email: recipient.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    subject = 'Your referral was a success!'

    mail(
      to: recipient.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end

  def referrer_converted_full(recipient:, log:)
    return false unless log.referral_link.owner_id == recipient.id
    return false unless log.referral_offer.code == ReferralOffer::DEFAULT

    @recipient = recipient
    @referred_users =
      log.referred_account&.users&.map(&:first_name)&.to_sentence
    @cta_url = deeplink_to_app('/overview')
    @payout =
      cents_to_rounded_dollar_string(log.referrer_payout_in_cents) ||
        'your bonus'
    @referral_url = recipient.referral_share_link
    headers['X-MC-Tags'] = 'referral-payout'
    if recipient.is_a?(User) && recipient.persisted?
      EmailLog.create(
        user: recipient,
        email: recipient.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    subject = "Cha-Ching: #{@payout} Time"

    mail(
      to: recipient.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end

  def referred_converted_full(recipient:, log:)
    return false unless log.referred_user_id == recipient.id
    return false unless log.referral_offer.code == ReferralOffer::DEFAULT

    @recipient = recipient
    @referrer = log.referrer_name
    @partner =
      if recipient.partners.count > 1
        'your partners'
      elsif recipient.onboarding_partner&.first_name.blank?
        'your partner'
      else
        recipient.onboarding_partner.first_name
      end

    @cta_url = deeplink_to_app('/overview')
    @payout = cents_to_rounded_dollar_string(log.referred_payout_in_cents)

    headers['X-MC-Tags'] = 'referral-referred-payout'
    if recipient.is_a?(User) && recipient.persisted?
      EmailLog.create(
        user: recipient,
        email: recipient.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    subject = "Cha-Ching: #{@payout} Bonus Earned"

    mail(
      to: recipient.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end

  def deactivated_referral_link(recipient:)
    @recipient = recipient
    @cta_url = messages_url
    headers['X-MC-Tags'] = 'deactivated-referral-link'
    if recipient.is_a?(User) && recipient.persisted?
      EmailLog.create(
        user: recipient,
        email: recipient.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    subject = 'Referral Review'

    mail(
      to: recipient.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: subject
    )
  end
end
