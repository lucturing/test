class CxMailer < ApplicationMailer
  def internal_test(email:)
    msg = 'Hi,'
    msg += "\n\nThis is a test of the Zeta CX email delivery system."
    msg += "\n\nFeel free to reply to this email if needed."
    msg += "\n\nThanks for your time!"
    msg += "\n\nZeta Engineering"
    msg += "\n"
    headers['X-MC-Tags'] = 'cx-test'

    mail(
      to: email,
      from: 'Engineering @ Zeta <secure@cx.askzeta.com>',
      subject: 'Testing our email delivery',
      body: msg
    )
  end
end
