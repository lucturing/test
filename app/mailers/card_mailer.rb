class CardMailer < ApplicationMailer
  def activated(user:, card:)
    @user = user
    @card = card

    mail(
      to: user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: 'card activated'
    )
  end

  def remind_to_activate(user:, card:)
    @user = user
    @card = card

    mail(
      to: user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: 'Reminder: Activate Your Card'
    )
  end

  def frozen(user:, card:)
    @user = user
    @card = card

    mail(
      to: user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: 'Your card has been frozen'
    )
  end

  def unfrozen(user:, card:)
    @user = user
    @card = card

    mail(
      to: user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: 'Your card has been unfrozen'
    )
  end

  def lost(user:, card:)
    @user = user
    @card = card

    mail(
      to: user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: 'Your card has been lost'
    )
  end

  def stolen(user:, card:)
    @user = user
    @card = card

    mail(
      to: user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: 'Your card has been stolen'
    )
  end

  def damaged(user:, card:)
    @user = user
    @card = card

    mail(
      to: user.delivery_email,
      from: 'no-reply@askzeta.com',
      subject: 'Your card has been damaged'
    )
  end
end
