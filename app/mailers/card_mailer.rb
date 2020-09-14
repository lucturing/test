class CardMailer < ApplicationMailer
  def activated(user:, card:)
    @user = user
    @card = card
    headers['X-MC-Tags'] = 'card-activated'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'activated'
    )

    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Your Zeta Card is ready for primetime'
    )
  end

  def use_card_reminder(user:)
    @user = user
    headers['X-MC-Tags'] = 'card-use-reminder'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'use_card_reminder'
    )

    mail(
      to: user.delivery_email,
      from: 'Jess from Zeta <support@askzeta.com>',
      subject: 'Quick Question'
    )
  end

  def remind_to_activate(user:, card:)
    @user = user
    @card = card
    msg =
      "Hi #{
        @user.first_name
      },\n\nWe sent you your very own Zeta Card but haven't seen it get activated. What's holding you back?\n\nWe're in the early days of building a joint bank account for coules like you and your feedback would be invaluable.\n\n"
    msg += "Thanks for your time!\n\nJess,\nProduct Manager at Zeta"
    headers['X-MC-Tags'] = 'card-activate-reminder'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'remind_to_activate'
    )

    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: "Your Zeta Card hasn't been Activated",
      body: msg
    )
  end

  def frozen(user:, card:)
    @user = user
    @card = card
    headers['X-MC-Tags'] = 'card-frozen'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'frozen'
    )

    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Your Zeta Card is frozen'
    )
  end

  def unfrozen(user:, card:)
    @user = user
    @card = card
    headers['X-MC-Tags'] = 'card-unfrozen'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'unfrozen'
    )
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Your Zeta Card is unfrozen'
    )
  end

  def lost(user:, card:)
    @user = user
    @card = card
    headers['X-MC-Tags'] = 'card-lost'
    EmailLog.create(
      user: user, email: user.email, mailer_class: 'CardMailer', mailer: 'lost'
    )
    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'A new Zeta Card was ordered'
    )
  end

  def replace(user:, card:)
    @user = user
    @card = card
    headers['X-MC-Tags'] = 'card-replace'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'replace'
    )

    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Replacing your Zeta Joint Card'
    )
  end

  def sent(user:)
    @user = user
    headers['X-MC-Tags'] = 'card-sent'
    EmailLog.create(
      user: user, email: user.email, mailer_class: 'CardMailer', mailer: 'sent'
    )

    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'Your Zeta Joint Card is on its way!'
    )
  end

  def stolen(user:, card:)
    @user = user
    @card = card
    headers['X-MC-Tags'] = 'card-stolen'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'stolen'
    )

    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'A new Zeta Card was ordered'
    )
  end

  def damaged(user:, card:)
    @user = user
    @card = card
    headers['X-MC-Tags'] = 'card-damaged'
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'damaged'
    )

    mail(
      to: user.delivery_email,
      from: 'Team Zeta <no-reply@askzeta.com>',
      subject: 'A new Zeta Card was ordered'
    )
  end
end
