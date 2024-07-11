module Mutations
  class CreateAdditionalOwnerInvite < BaseMutation
    description 'Creates an invitation for an additional owner to an account'

    argument :first_name, String, required: true
    argument :last_name, String, required: true
    argument :email, String, required: true
    argument :phone_number, String, required: true
    argument :account_id, ID, required: true
    argument :idempotency_key, String, required: true
    argument :existing_user_id, ID, required: false
    argument :persona, String, required: false

    field :invitation, Types::InvitationType, null: true
    field :errors, [Types::ErrorType], null: true

    def errors(field, error)
      OpenStruct.new(invitation: nil, errors: [error_response(field, error)])
    end

    def resolve(
      first_name:,
      last_name:,
      email:,
      phone_number:,
      account_id:,
      existing_user_id: nil,
      persona: nil,
      idempotency_key:
    )
      return errors('user', 'Must be signed in') unless current_user
      normalized_email = email.downcase
      normalized_phone_number = phone_number&.gsub(/\D+/, '')

      account = current_user.accounts.open.find_by(id: account_id)
      unless account
        return(
          errors(
            'notEligible',
            'That account is not eligible for additional owners'
          )
        )
      end

      # Account not closed and not pending closed and not locked.
      if account.closed? || account.pending_close? || account.locked? ||
           account.individual?
        return(
          errors(
            'notEligible',
            'That account is not eligible for additional owners'
          )
        )
      end

      existing_invite =
        Invitation
          .where(
            account: account,
            email: normalized_email,
            phone_number: normalized_phone_number
          )
          .not_expired
          .not_deleted
          .not_declined
          .unclaimed
          .not_full_claimed
          .first

      if existing_invite
        return OpenStruct.new(invitation: existing_invite, errors: [])
      end

      unless account.team.feature_enabled?(TeamFeature::ADDITIONAL_OWNERS)
        ErrorLog.create(
          location: "#{self.class}#resolve",
          data: {
            first_name: first_name,
            last_name: last_name,
            email: email,
            phone_number: phone_number,
            account_id: account_id,
            existing_user_id: existing_user_id,
            idempotency_key: idempotency_key
          },
          message: 'team feature not enabled'
        )
        return(
          errors(
            'notEligible',
            'This person is not eligible to be a new member on this account. Please contact Concierge.'
          )
        )
      end

      user_to_invite =
        if existing_user_id
          account.household.members.find_by(id: existing_user_id)
        else
          nil
        end

      if !user_to_invite
        # this is a net new user, so check open slots
        unless account.household.remaining_member_slots.positive?
          ErrorLog.create(
            location: "#{self.class}#resolve",
            data: {
              first_name: first_name,
              last_name: last_name,
              email: email,
              phone_number: phone_number,
              account_id: account_id,
              existing_user_id: existing_user_id,
              idempotency_key: idempotency_key
            },
            message: 'household out of slots'
          )
          return(
            errors(
              'notEligible',
              'Sorry, the household for that account is at its member limit.'
            )
          )
        end
      end

      # Good First Name
      normalized_fname = first_name&.strip&.remove_smart_quotes
      fname_validator = Users::NameValidator.new(normalized_fname)
      if fname_validator.invalid?
        return(
          errors(
            'first_name',
            "Sorry, your first name #{fname_validator.error_message}."
          )
        )
      end

      # Good Last Name
      normalized_lname = last_name&.strip&.remove_smart_quotes
      lname_validator = Users::NameValidator.new(normalized_lname)
      if lname_validator.invalid?
        return(
          errors(
            'last_name',
            "Sorry, your last name #{lname_validator.error_message}."
          )
        )
      end

      # Good Email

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

      # Good Phone Number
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

      existing_user = User.where('lower(email) = ?', normalized_email).first
      if existing_user
        # if someone has this email, check the phone number match
        if existing_user.phone_number != normalized_phone_number
          return(
            errors(
              'incorrectInfo',
              "Please verify this information with #{first_name} to continue."
            )
          )
        end

        # User not involved with fraudulent accounts.
        if existing_user
             .accounts
             .select { |a| a.involved_in_fraud? || a.locked? }
             .present?
          ErrorLog.create(
            location: "#{self.class}#resolve",
            data: {
              first_name: first_name,
              last_name: last_name,
              email: email,
              phone_number: phone_number,
              account_id: account_id,
              existing_user_id: existing_user_id,
              idempotency_key: idempotency_key
            },
            message: 'user involved in fraud / locked'
          )
          return(
            errors(
              'notEligible',
              'This person is not eligible to be a new member on this account.'
            )
          )
        end

        # User has not been denied before
        if existing_user.person_applications.denied.present?
          ErrorLog.create(
            location: "#{self.class}#resolve",
            data: {
              first_name: first_name,
              last_name: last_name,
              email: email,
              phone_number: phone_number,
              account_id: account_id,
              existing_user_id: existing_user_id,
              idempotency_key: idempotency_key
            },
            message: 'user has denied person applications'
          )
          return(
            errors(
              'notEligible',
              'This person is not eligible to be a new member on this account.'
            )
          )
        end
      else
        existing_user = User.find_by(phone_number: normalized_phone_number)

        # if we couldnt find a user by the email, and someone already has this phone
        # number, it doesnt match so reject.
        if existing_user
          return(
            errors(
              'incorrectInfo',
              "Please verify this information with #{first_name} to continue."
            )
          )
        end
      end

      dupe_invitation =
        Invitation.not_expired.not_deleted.not_declined.find_by(
          account: account,
          email: normalized_email
        ) ||
          Invitation.not_expired.not_deleted.not_declined.find_by(
            account: account,
            phone_number: normalized_phone_number
          )

      if dupe_invitation
        return(
          errors(
            'email',
            'Sorry, this looks like a duplicate invitation. Please check the info and try again.'
          )
        )
      end

      begin
        IdempotencyKey.create!(key: idempotency_key, user: current_user)
      rescue ActiveRecord::RecordNotUnique
        return(
          errors(
            'idempotency_key',
            'Sorry, this looks like a duplicate request. Please try again.'
          )
        )
      end

      if existing_user && account.user_ids.include?(existing_user.id.to_i)
        return(
          errors(
            'email',
            'Sorry, this person is already an account owner for this account.'
          )
        )
      end

      # if i got this far, then either i have a valid existing user that can be invited
      # or i have an identity that doesnt currently exist. This is good.
      user = user_to_invite || existing_user
      invitation =
        Invitation.create!(
          invitation_type: Invitation::AO_TYPE,
          first_name: normalized_fname,
          last_name: normalized_lname,
          email: normalized_email,
          phone_number: normalized_phone_number,
          sender: current_user,
          account: account,
          existing_user: user,
          subtype: user&.id ? 'existing_user' : 'new_user',
          persona: persona,
          is_new_to_household:
            user ? !account.household.includes_member?(user: user) : true
        )

      if invitation.persisted?
        invitation.enqueue_delivery
        invitation
          .account
          .users
          .map do |user|
            ActivityEvent.create(
              user: user,
              event: Activity::AdditionalOwners::InvitationCreated::EVENT,
              meta: {
                id: invitation.id,
                async: true
              }
            )
          end
        if invitation.existing_user
          ActivityEvent.create(
            user: invitation.existing_user,
            event: Activity::AdditionalOwners::ExistingUserInvited::EVENT,
            meta: {
              id: invitation.id,
              async: true
            }
          )
        end
        return OpenStruct.new(invitation: invitation, errors: [])
      else
        return(
          errors('invitation', 'Sorry, we could not create your invitation.')
        )
      end
    end
  end
end
