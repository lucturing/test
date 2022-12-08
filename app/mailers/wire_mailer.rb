class WireMailer < ApplicationMailer
  include RouteHelper

  def wire_created(user:, transfer:)
    @user = user
    @transfer = transfer
    @cta_url = show_transfer_url(transfer)
    headers['X-MC-Tags'] = 'wire-created'
    if user.is_a? User
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your wire is under review'
    )
  end

  def wire_processed(user:, transfer:)
    @user = user
    @transfer = transfer
    @cta_url = show_transfer_url(transfer)
    @referral_url = user.referral_share_link
    headers['X-MC-Tags'] = 'wire-processed'
    if user.is_a? User
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: __callee__
      )
    end
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <concierge@askzeta.com>',
      subject: 'Your wire is on the way'
    )
  end
end
