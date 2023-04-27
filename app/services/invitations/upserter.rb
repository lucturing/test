module Invitations
  class Upserter
    attr_reader :email, :phone_number, :sender, :errors

    def initialize(email:, phone_number:, sender:)
      @email = email
      @phone_number = phone_number.to_s.gsub(/\D+/, '')
      @sender = sender
      @errors = []
    end

    def invitation
      return @invitation if @invitation
      @invitation =
        if sender.invitations.unclaimed.empty?
          Invitation.new(
            sender: sender,
            email: email,
            phone_number: phone_number
          )
        else
          sender
            .invitations
            .unclaimed
            .last
            .tap do |inv|
              inv.update(email: email, phone_number: phone_number)
              inv
            end
        end
    end

    def log_errors
      AnalyticsEvent.create(
        name: 'invitation-creation-failed',
        source: 'Mutations::CreateInvitation',
        data: {
          errors: errors
        },
        user: sender
      )
    end

    def process
      validate_phone_number
      if errors.present?
        log_errors
        return false
      end
      validate_email

      if errors.present?
        log_errors
        return false
      end

      invitation.save
    end

    def validate_phone_number
      if phone_number.empty?
        @errors << { phone_number: 'Is invalid' }
        return
      end

      exists =
        Invitation
          .where.not(id: sender.invitations.unclaimed.pluck(:id))
          .where(phone_number: phone_number)
          .present?

      if exists
        @errors << { phone_number: 'Has been previously invited' }
        return
      end

      identity = Heimdall::User.find_by_email(email)&.data
      if identity&.id && identity.phone_number.present?
        if identity.phone_number.to_s.gsub(/\D+/, '') != phone_number
          @errors << {
            phone_number: "Doesn't match what we have on file for #{email}."
          }
          return
        end
      end
    end

    def validate_email
      if email.downcase == sender.email.downcase
        @errors << {
          email: "Your partner's email cannot be your own email address."
        }
        return
      end
      exists =
        Invitation
          .where.not(id: sender.invitations.unclaimed.pluck(:id))
          .where(email: email)
          .present?

      if exists
        @errors << { email: 'Has been previously invited' }
        return
      end

      email_validator = Users::EmailValidator.new(email)
      if email_validator.invalid?
        @errors << {
          email: "Sorry, your partner's email #{email_validator.error_message}."
        }
        return
      end

      identity = Heimdall::User.find_by_phone_number(phone_number)&.data
      if identity&.email && identity.email != email
        @errors << {
          email: "Doesn't match what we have on file for #{phone_number}."
        }
        return
      end
    end
  end
end
