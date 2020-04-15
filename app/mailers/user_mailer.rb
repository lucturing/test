class UserMailer < ApplicationMailer
  def profile_changed(user:, fields:)
    @user = user
    @fields = fields
    mail(
      to: user.delivery_email,
      from: 'Zeta Team <no-reply@askzeta.com>',
      subject: 'Your Zeta profile information was changed'
    )
  end

  def reset_password(user:)
    @user = user
    mail(
      to: user.delivery_email,
      from: 'Zeta Team <no-reply@askzeta.com>',
      subject: 'You asked to reset your password.'
    )
  end

  def partner_claimed(user:)
    @user = user
    mail(
      to: user.delivery_email,
      from: 'Zeta Team <no-reply@askzeta.com>',
      subject: "#{@user.partner.first_name} has joined Zeta!"
    )
  end

  def welcome_part_two(user:)
    @user = user

    mail(
      to: user.delivery_email,
      from: 'Zeta Team <no-reply@askzeta.com>',
      subject: 'First comes love, then comes money'
    )
  end

  def verify(user:)
    @user = user
    mail(
      to: user.delivery_email,
      from: 'Zeta Team <no-reply@askzeta.com>',
      subject: 'Verify your email'
    )
  end
end
