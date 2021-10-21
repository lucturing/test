class WireMailer < ApplicationMailer
  include RouteHelper

  def wire_created(user:, transfer:)
    @user = user
    @transfer = transfer
    @cta_url = show_transfer_url(transfer)
    headers['X-MC-Tags'] = 'wire-created'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: self.class.name,
      mailer: __callee__
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <vip@askzeta.com>',
      subject: 'LOOK MA A WIRE IS CREATED'
    )
  end

  def wire_processed(user:, transfer:)
    @user = user
    @transfer = transfer
    @cta_url = show_transfer_url(transfer)
    headers['X-MC-Tags'] = 'wire-processed'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: self.class.name,
      mailer: __callee__
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Concierge <vip@askzeta.com>',
      subject: 'LOOK MA A WIRE IS PROCESSED'
    )
  end
end
