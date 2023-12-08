class ChangeRequestMailer < ApplicationMailer
  include RouteHelper
  include ApplicationHelper

  def submitted(request:)
    headers['X-MC-Tags'] = 'change-request-submitted'
    if request.user.is_a?(User) && request.user&.persisted?
      EmailLog.create(
        user: request.user,
        email: request.user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    @user = request.user
    @fields_that_will_change =
      "#{request.apply_to.to_sentence} #{'address'.pluralize(request.apply_to.count)}"
    @change_summary = request.change_summary
    @cta_url = messages_url
    @referral_url = @user.referral_share_link
    mail(
      to: request.user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: "We've received a request to update your personal information"
    )
  end

  def approved(request:)
    headers['X-MC-Tags'] = 'change-request-approved'
    if request.user.is_a?(User) && request.user&.persisted?
      EmailLog.create(
        user: request.user,
        email: request.user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    @user = request.user
    @fields_that_will_change =
      "#{request.apply_to.to_sentence} #{'address'.pluralize(request.apply_to.count)}"
    @change_summary = request.change_summary
    @cta_url = messages_url
    @referral_url = @user.referral_share_link

    mail(
      to: request.user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your address change has been approved'
    )
  end

  def reminder(request:)
    headers['X-MC-Tags'] = 'change-request-reminder'
    if request.user.is_a?(User) && request.user&.persisted?
      EmailLog.create(
        user: request.user,
        email: request.user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    @user = request.user
    @cta_url = update_address_url

    @referral_url = @user.referral_share_link

    mail(
      to: request.user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'We need some more information'
    )
  end
end
