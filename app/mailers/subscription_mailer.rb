class SubscriptionMailer < ApplicationMailer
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
end
