class FboOptInMailer < ApplicationMailer
  def whats_next(user:)
    @user = user
    if user.persisted? && user.is_a?(User)
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: 'whats_next'
      )
    end
    headers['X-MC-Tags'] = 'fbo_whats_next'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Thank you for opting in!'
    )
  end

  def reminder(user:)
    @user = user
    @cta_url =
      "https://#{
        ENV['SERVER_ENV'] == 'production' ? 'card' : 'card-preprod'
      }.askzeta.com/opt-in-reminder"
    @cutoff_date = Date.parse('2021-09-02')

    if user.persisted? && user.is_a?(User)
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: self.class.name,
        mailer: 'reminder'
      )
    end
    headers['X-MC-Tags'] = 'fbo_reminder'
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Your Zeta Joint Card Upgrade'
    )
  end
end
