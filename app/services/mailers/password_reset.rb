require 'erb'

module Mailers
  class PasswordReset < GenericMailer
    TEMPLATE = 'reset-password-instructions'

    attr_accessor :pfm_user

    def initialize(pfm_user:)
      @pfm_user = pfm_user
    end

    def deliver
      message_data = {
        tags: ['reset-password-instructions', ENV['SERVER_ENV']],
        to: [{
          name: pfm_user.first_name,
          email: pfm_user.email
        }],
        global_merge_vars: [
          {
            name: 'reset_password_link',
            content: password_reset_url(pfm_user.reset_password_token)
          }
        ]
      }

      deliver_template(template_name: TEMPLATE, data: message_data)
    end
  end
end
