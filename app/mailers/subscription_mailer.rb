class SubscriptionMailer < ApplicationMailer
  include ApplicationHelper
  include RouteHelper

  def nsf_canceled(user:, subscription:)
    @user = user
    @subscription = subscription
    @cta_url = zetaplus_url
    headers['X-MC-Tags'] = 'subscription-nsf-canceled'
    if user.is_a? User
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your Zeta+ Subscription is canceled'
    )
  end

  def invoice_past_due(user:, invoice:)
    @user = user
    @invoice = invoice
    @cta_url = overview_url
    headers['X-MC-Tags'] = 'subscription-invoice-past-due'
    if user.is_a? User
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end

    mail(
      to: user.email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your Zeta+ Subscription is pending cancellation'
    )
  end
end
