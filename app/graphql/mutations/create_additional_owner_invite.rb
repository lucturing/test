module Mutations
  class CreateAdditionalOwnerInvite < BaseMutation
    description 'Creates an invitation for an additional owner to an account'

    argument :first_name, String, required: true
    argument :last_name, String, required: true
    argument :email, String, required: true
    argument :phone_number, String, required: true
    argument :account_id, ID, required: true

    field :invitation, Types::InvitationType, null: true
    field :errors, [Types::ErrorType], null: true

    def errors(field, error)
      OpenStruct.new(invitation: nil, errors: [error_response(field, error)])
    end

    def resolve(first_name:, last_name:, email:, phone_number:, account_id:)
      return errors('user', 'Must be signed in') unless current_user

      account = current_user.accounts.open.find_by(id: account_id)
      unless account
        return(
          errors(
            'account_id',
            'That account is not eligible for additional owners'
          )
        )
      end

      fname_validator = Users::NameValidator.new(first_name)
      if fname_validator.invalid?
        return(
          errors(
            'first_name',
            "Sorry, your first name #{fname_validator.error_message}."
          )
        )
      end
      lname_validator = Users::NameValidator.new(last_name).invalid?
      if lname_validator.invalid?
        return(
          errors(
            'last_name',
            "Sorry, your last name #{fname_validator.error_message}."
          )
        )
      end
      normalized_email = email.downcase
      if Users::EmailValidator.new(normalized_email).invalid?
        return(
          errors('email', 'Sorry, your email is not a valid email address.')
        )
      end
      if current_user.email == normalized_email
        return(
          errors(
            'email',
            'Sorry, you cannot invite yourself to be an additional owner.'
          )
        )
      end

      normalized_phone_number = phone_number&.gsub(/\D+/, '')
      unless normalized_phone_number&.length == 10
        return(
          errors(
            'phone_number',
            'Sorry, your phone number must be ten digits in length.'
          )
        )
      end
      if current_user.phone_number == normalized_phone_number
        return(
          errors(
            'email',
            'Sorry, you cannot invite yourself to be an additional owner.'
          )
        )
      end

      existing_user = User.where('lower(email) = ?', email.downcase).first
      if existing_user
        # if someone has this email, check the phone number match
        if existing_user.phone_number != normalized_phone_number
          return(
            errors(
              'email',
              "Sorry, that information doesn't match what we have on file"
            )
          )
        end
        # validate fraud things
      else
        existing_user = User.find_by(phone_number: normalized_phone_number)

        # if we couldnt find a user by the email, and someone already has this phone
        # number, it doesnt match so reject.
        if existing_user
          return(
            errors(
              'phone_number',
              "Sorry, that information doesn't match what we have on file"
            )
          )
        end
      end

      # validate that the account is not locked

      upserter =
        ::Invitations::Upserter.new(
          email: email,
          phone_number: phone_number,
          sender: current_user
        )
      upserter.process

      if upserter.errors.present?
        return(
          OpenStruct.new(
            invitation: nil,
            errors: [
              error_response(
                upserter.errors.first.keys.first,
                upserter.errors.first.values.first
              )
            ],
            pending_invitation_token: nil
          )
        )
      end

      user_updater.process

      if upserter.invitation.persisted?
        Analytics::Tracker.track_p2_invited(
          user: current_user,
          ip_address: request_ip
        )

        OpenStruct.new(
          invitation: upserter.invitation,
          errors: [],
          pending_invitation_token: nil
        )
      else
        OpenStruct.new(
          invitation: nil,
          errors: model_errors(upserter.invitation),
          pending_invitation_token: nil
        )
      end
    end
  end
end
