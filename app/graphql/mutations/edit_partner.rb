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

      if partner.tp_id
        return(
          OpenStruct.new(
            user: nil, errors: [error_response('user', 'cannot do this')]
          )
        )
      end

      update_pfm_user(args)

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

      update_user_profile(args)

      return OpenStruct.new(user: partner, errors: [])
    end

    def update_pfm_user(args)
      to_update = {}
      to_update[:first_name] = args[:first_name] if args[:first_name].present?
      to_update[:last_name] = args[:last_name] if args[:last_name].present?
      to_update[:email] = args[:email] if args[:email].present?
      if args[:phone_number].present?
        to_update[:phone_number] = args[:phone_number]
      end

      current_user.partner.pfm_user.update(to_update) if to_update.keys.size > 0
    end

    def update_user_profile(args)
      to_update = {}
      %i[street_address1 city state zipcode date_of_birth].map do |key|
        to_update[key] = args[key] if args[key].present?
      end
      to_update[:street_address_2] = args[:street_address2]

      if args[:ssn].present?
        to_update[:ssn] = args[:ssn]
        to_update[:ssn_last_4] = args[:ssn].last(4)
      end

      current_user.partner.profile.update(to_update) if to_update.keys.size > 0
    end

    def args_includes_address?(args)
      (args[:street_address_1].present? || args[:street_address1].present?) &&
        args[:city].present? && args[:state].present? && args[:zipcode].present?
    end
  end
end
