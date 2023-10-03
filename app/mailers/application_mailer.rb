class ApplicationMailer < ActionMailer::Base
  include ApplicationHelper
  include RouteHelper

  helper ApplicationHelper
  helper RouteHelper

  default from: 'Team Zeta <no-reply@askzeta.com>'
  layout 'mailer'

  def log_email(mailer)
    if @user.is_a?(User) && @user.persisted?
      EmailLog.create(
        user: @user,
        email: @user.email,
        mailer_class: self.class.name,
        mailer: mailer
      )
    end
  end
end
