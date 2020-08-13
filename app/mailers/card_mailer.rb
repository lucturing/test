class CardMailer < ApplicationMailer
  def activated(user:, card:)
    @user = user
    @card = card
    headers['X-MC-Tags'] = "card-activated"
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'activated'
    )

    mail(
      to: user.delivery_email,
      from: 'Zeta Team <no-reply@askzeta.com>',
      subject: 'Your Zeta Card is ready for primetime'
    )
  end

  def use_card_reminder(user:)
    @user = user
    msg = "Hi #{@user.first_name},"
    msg += "\n\nWe noticed you haven’t used your Zeta Card yet. We’re just curious, what’s holding you back?"
    msg += "\n\nWe’re in the early days of building a joint bank account for couples like you and your feedback would be invaluable."
    msg += "\n\nThanks for your time!"
    msg += "\n\nJess"
    msg += "\nProduct Manager at Zeta"
    headers['X-MC-Tags'] = "card-use-reminder"
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'use_card_reminder'
    )

    mail(
      to: user.delivery_email,
      from: 'Jess from Zeta <support@askzeta.com>',
      subject: 'Quick Question',
      body: msg
    )
  end

  def remind_to_activate(user:, card:)
    @user = user
    @card = card
    msg = "Hi #{@user.first_name},\n\nWe sent you your very own Zeta Card but haven't seen it get activated. What's holding you back?\n\nWe're in the early days of building a joint bank account for coules like you and your feedback would be invaluable.\n\n"
    msg += "Thanks for your time!\n\nJess,\nProduct Manager at Zeta"
    headers['X-MC-Tags'] = "card-activate-reminder"
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'remind_to_activate'
    )

    mail(
      to: user.delivery_email,
      from: 'Zeta Support <support@@askzeta.com>',
      subject: "Your Zeta Card hasn't been Activated",
      body: msg
    )
  end

  def frozen(user:, card:)
    @user = user
    @card = card
    headers['X-MC-Tags'] = "card-frozen"
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'frozen'
    )

    mail(
      to: user.delivery_email,
      from: 'Zeta Team <no-reply@askzeta.com>',
      subject: 'Your Zeta Card is frozen'
    )
  end

  def unfrozen(user:, card:)
    @user = user
    @card = card
    headers['X-MC-Tags'] = "card-unfrozen"
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'unfrozen'
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Team <no-reply@askzeta.com>',
      subject: 'Your Zeta Card is unfrozen'
    )
  end

  def lost(user:, card:)
    @user = user
    @card = card
    headers['X-MC-Tags'] = "card-lost"
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'lost'
    )
    mail(
      to: user.delivery_email,
      from: 'Zeta Team <no-reply@askzeta.com>',
      subject: 'A new Zeta Card was ordered'
    )
  end

  def stolen(user:, card:)
    @user = user
    @card = card
    headers['X-MC-Tags'] = "card-stolen"
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'stolen'
    )

    mail(
      to: user.delivery_email,
      from: 'Zeta Team <no-reply@askzeta.com>',
      subject: 'A new Zeta Card was ordered'
    )
  end

  def damaged(user:, card:)
    @user = user
    @card = card
    headers['X-MC-Tags'] = "card-damaged"
    EmailLog.create(
      user: user,
      email: user.email,
      mailer_class: 'CardMailer',
      mailer: 'damaged'
    )

    mail(
      to: user.delivery_email,
      from: 'Zeta Team <no-reply@askzeta.com>',
      subject: 'A new Zeta Card was ordered'
    )
  end
end
