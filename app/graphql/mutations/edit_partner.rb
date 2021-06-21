module Mutations
  class EditPartner < BaseMutation
    description "Edit the current user's partner and profile details"

    argument :date_of_birth,
             String,
             required: false,
             description: "The partner's date of birth in YYYY-MM-DD format"
    argument :email,
             String,
             required: false, description: "The partner's email address"
    argument :first_name,
             String,
             required: false, description: "The partner's first name"
    argument :last_name,
             String,
             required: false, description: "The partner's last name"
    argument :phone_number,
             String,
             required: false, description: "The partner's phone number"
    argument :ssn,
             String,
             required: false,
             description: "The partner's social security number"

    # Address & Verification
    argument :city, String, required: false, description: "The partner's city"
    argument :state, String, required: false, description: "The partner's state"
    argument :street_address_1,
             String,
             required: false, description: "The partner's street address"
    argument :street_address_2,
             String,
             required: false, description: "The partner's street address 2"
    argument :zipcode,
             String,
             required: false, description: "The partner's zipcode"
    argument :skip_address_verify,
             Boolean,
             required: false,
             description: 'If we should skip address verification'

    field :user, Types::UserType, null: true, description: 'The updated partner'
    field :errors, [Types::ErrorType], null: true, description: 'Any errors'

    def resolve(**args)
      unless current_user
        return(
          OpenStruct.new(
            user: nil, errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      partner = current_user.partner

      unless partner
        return(
          OpenStruct.new(
            user: nil, errors: [error_response('user', 'must have a partner')]
          )
        )
      end

      if partner.last_person_application_external_id
        return(
          OpenStruct.new(
            user: nil, errors: [error_response('user', 'cannot do this')]
          )
        )
      end

      to_update = {}
      if args[:first_name].present?
        to_update[:first_name] = args[:first_name].strip
      end
      if args[:last_name].present?
        to_update[:last_name] = args[:last_name].strip
      end

      if args[:email].present? && args[:email] != current_user.email
        if PfmUser.where(email: args[:email]).where.not(id: partner.pfm_user.id)
             .map(&:user).present?
          return(
            OpenStruct.new(
              user: nil,
              errors: [
                error_response('email', 'That email address is already in-use.')
              ]
            )
          )
        else
          if Invitation.unclaimed.where(email: args[:email]).exists?
            return(
              OpenStruct.new(
                user: nil,
                errors: [
                  error_response(
                    'email',
                    'An invitation for that email already exists.'
                  )
                ]
              )
            )
          else
            to_update[:email] = args[:email]
          end
        end
      end

      if args[:phone_number].present? &&
           args[:phone_number] != current_user.phone_number
        if PfmUser.where(phone_number: args[:phone_number]).where.not(
             id: partner.pfm_user.id
           ).map(&:user).present?
          return(
            OpenStruct.new(
              user: nil,
              errors: [
                error_response(
                  'phone_number',
                  'That phone number is already in-use.'
                )
              ]
            )
          )
        else
          if Invitation.unclaimed.where(email: args[:email]).exists?
            return(
              OpenStruct.new(
                user: nil,
                errors: [
                  error_response(
                    'email',
                    'That phone number has an unclaimed invitation.'
                  )
                ]
              )
            )
          else
            to_update[:phone_number] = args[:phone_number]
          end
        end
      end

      partner.pfm_user.update(to_update) if to_update.keys.size > 0

      if args_includes_address?(args) &&
           args[:skip_address_verify].to_s != 'true'
        verified =
          Address::Verifier.new(
            street_address_one:
              (args[:street_address_1] || args[:street_address1]),
            city: args[:city],
            state: args[:state],
            zipcode: args[:zipcode]
          ).verified?

        if !verified
          return(
            OpenStruct.new(
              user: current_user,
              errors: [
                error_response('street_address_1', 'is not a valid address')
              ]
            )
          )
        end
      end

      to_update = {}
      %i[street_address_1 city state zipcode date_of_birth].map do |key|
        to_update[key] = args[key] if args[key].present?
      end
      if args[:street_address1].present?
        to_update[:street_address_1] = args[:street_address1]
      end

      if args[:street_address2].present?
        to_update[:street_address_2] = args[:street_address2]
      end

      if partner.profile&.legal_first_name.blank?
        to_update[:legal_first_name] =
          args[:first_name]&.strip || partner.pfm_user&.first_name
      end

      if args[:ssn].present?
        to_update[:ssn] = args[:ssn]
        to_update[:ssn_last_4] = args[:ssn].last(4)
      end

      partner.profile.update(to_update) if to_update.keys.size > 0

      return OpenStruct.new(user: partner, errors: [])
    end

    def args_includes_address?(args)
      (args[:street_address_1].present? || args[:street_address1].present?) &&
        args[:city].present? && args[:state].present? && args[:zipcode].present?
    end
  end
end
