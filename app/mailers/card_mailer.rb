class CardMailer < ApplicationMailer
  def activated(user:, card:)
    @user = user
    @card = card

    mail(
      to: user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: 'Your Zeta Card is ready for primetime'
    )
  end

  def remind_to_activate(user:, card:)
    @user = user
    @card = card

    mail(
      to: user.delivery_email,
      from: 'support@@askzeta.com',
      subject: "Your Zeta Card hasn't been Activated"
    )
  end

  def frozen(user:, card:)
    @user = user
    @card = card

    mail(
      to: user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: 'Your Zeta Card is frozen'
    )
  end

  def unfrozen(user:, card:)
    @user = user
    @card = card

    mail(
      to: user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: 'Your Zeta Card is unfrozen'
    )
  end

  def lost(user:, card:)
    @user = user
    @card = card

    mail(
      to: user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: 'A new Zeta Card was ordered'
    )
  end

  def stolen(user:, card:)
    @user = user
    @card = card

    mail(
      to: user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: 'A new Zeta Card was ordered'
    )
  end

  def damaged(user:, card:)
    @user = user
    @card = card

    mail(
      to: user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: 'A new Zeta Card was ordered'
    )
  end
end
