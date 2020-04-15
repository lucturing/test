module Mutations
  class EditUser < BaseMutation
    description 'Edit user and profile details'

    argument :anniversary, String, required: false
    argument :date_of_birth, String, required: false
    argument :email, String, required: false
    argument :first_name, String, required: false
    argument :individual_annual_income, String, required: false
    argument :last_name, String, required: false
    argument :occupation, String, required: false
    argument :pay_frequency, String, required: false
    argument :phone_number, String, required: false
    argument :relationship_status, String, required: false
    argument :source_of_income, String, required: false
    argument :ssn, String, required: false
    argument :team_name, String, required: false

    # Address & Verification
    argument :city, String, required: false
    argument :skip_address_verify, Boolean, required: false
    argument :state, String, required: false
    argument :street_address_1, String, required: false
    argument :street_address_2, String, required: false
    argument :zipcode, String, required: false

    # Partner attrs
    argument :pending_partner_first_name, String, required: false
    argument :pending_partner_last_name, String, required: false

    field :user, Types::UserType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(**args)
      return OpenStruct.new(
        user: nil,
        errors: [error_response('user', 'must be signed in')]
      ) unless current_user

      update_pfm_user(args)

      if args_includes_address?(args) && args[:skip_address_verify].to_s != 'true'
        verified = Address::Verifier.new(
          street_address_one: (args[:street_address_1] || args[:street_address1]),
          city: args[:city],
          state: args[:state],
          zipcode: args[:zipcode]
        ).verified?

        if !verified
          return OpenStruct.new(
            user: current_user,
            errors: [error_response('street_address_1', 'is not a valid address')]
          )
        end
      end

      update_user_profile(args)

      if args[:relationship_status].present?
        current_user.relationships.last&.update(status: args[:relationship_status])
      end

      if args[:team_name].present?
        current_user.update(team_name: args[:team_name])
        current_user.partner.update(team_name: args[:team_name]) if current_user.partner
      end

      changed_fields = fields_changed_to_notify(args)
      if changed_fields.present?
        UserMailer.profile_changed(user: current_user, fields: changed_fields).deliver
      end

      return OpenStruct.new(
        user: current_user,
        errors: []
      )
    end

    def update_pfm_user(args)
      to_update = {}
      to_update[:first_name] = args[:first_name] if args[:first_name].present?
      to_update[:last_name] = args[:last_name] if args[:last_name].present?
      to_update[:email] = args[:email] if args[:email].present?
      to_update[:phone_number] = args[:phone_number] if args[:phone_number].present?

      current_user.pfm_user.update(to_update) if to_update.keys.size > 0
    end

    def update_user_profile(args)
      to_update = {}

      # Address Details - the missing _ before 1 and 2 is important b/c of how it formats fields
      to_update[:street_address_1] = args[:street_address_1] if args[:street_address_1].present?
      to_update[:street_address_2] = args[:street_address_2] if args[:street_address_2] != nil
      to_update[:street_address_1] = args[:street_address1] if args[:street_address1].present?
      to_update[:street_address_2] = args[:street_address2] if args[:street_address2] != nil
      to_update[:city] = args[:city] if args[:city].present?
      to_update[:state] = args[:state] if args[:state].present?
      to_update[:zipcode] = args[:zipcode] if args[:zipcode].present?

      # Demographic Details
      if args[:anniversary].present?
        to_update[:anniversary] = args[:anniversary]
        current_user.partner.profile.update(anniversary: args[:anniversary]) if current_user.partner
      end

      to_update[:date_of_birth] = args[:date_of_birth] if args[:date_of_birth].present?
      to_update[:individual_annual_income] = args[:individual_annual_income] if args[:individual_annual_income].present?
      to_update[:occupation] = args[:occupation] if args[:occupation].present?
      to_update[:pay_frequency] = args[:pay_frequency] if args[:pay_frequency].present?
      to_update[:source_of_income] = args[:source_of_income] if args[:source_of_income].present?

      # Partner Details
      to_update[:pending_partner_first_name] = args[:pending_partner_first_name] if args[:pending_partner_first_name]
      to_update[:pending_partner_last_name] = args[:pending_partner_last_name] if args[:pending_partner_last_name]

      # Encrypted data - Strongbox auto-encrypts on setting
      to_update[:ssn] = args[:ssn] if args[:ssn].present?
      current_user.profile.update(to_update) if to_update.keys.size > 0
    end

    def args_includes_address?(args)
      (args[:street_address_1].present? || args[:street_address1].present?) && args[:city].present? &&
      args[:state].present? && args[:zipcode].present?
    end

    def fields_changed_to_notify(args)
      f = []
      f << ['address'] if args[:street_address1].present? || args[:street_address_1].present? || args[:street_address_2] != nil || args[:street_address2] != nil || args[:city].present? || args[:state].present? || args[:zipcode].present?
      f << ['phone number'] if args[:phone_number].present?
      f << ['email'] if args[:email].present?
      f
    end
  end
end