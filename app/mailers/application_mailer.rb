class ApplicationMailer < ActionMailer::Base
  include ApplicationHelper
  include RouteHelper

  helper ApplicationHelper
  helper RouteHelper

  default from: 'Team Zeta <no-reply@askzeta.com>'
  layout 'mailer'
end
