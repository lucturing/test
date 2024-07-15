module Companions
  class IdentityFinder
    attr_reader :email, :phone_number, :errors, :identity

    def initialize(email:, phone_number:)
      @email = email
      @phone_number = phone_number
      @errors = []
    end

    def heimdall_email_identity
      return @heimdall_email_identity if @heimdall_email_identity
      r = Heimdall::User.find_by_email(email)&.data
      @heimdall_email_identity = r.id.present? ? r : nil
    end

    def heimdall_phone_identity
      return @heimdall_phone_identity if @heimdall_phone_identity
      r = Heimdall::User.find_by_phone_number(phone_number)&.data
      @heimdall_phone_identity = r.id.present? ? r : nil
    end

    def process
      if heimdall_email_identity.nil? && heimdall_phone_identity.nil?
        # super happy path - noone exists with this info.
        @identity = nil
        return
      end

      if heimdall_email_identity.present? && heimdall_phone_identity.nil?
        # email exists, phone doesnt match
        errors << {
          phone_number:
            "Sorry, that doesn't match what we have on file for #{email}"
        }
      end
      if heimdall_email_identity.nil? && heimdall_phone_identity.present?
        # phone exists, email doesnt match
        errors << {
          email:
            "Sorry, that doesn't match what we have on file for #{phone_number}"
        }
      end

      unless heimdall_email_identity.present? &&
               heimdall_phone_identity.present?
        return
      end

      unless heimdall_email_identity.id == heimdall_phone_identity.id
        # email and phone exist, but belong to different users.
        errors << {
          phone_number:
            "Sorry, that doesn't match what we have on file for #{email}"
        }
      end

      # the same identity exists for both email and phone
      @identity = heimdall_email_identity
    end
  end
end
