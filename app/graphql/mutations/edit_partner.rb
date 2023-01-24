module Mutations
  class EditPartner < BaseMutation
    description "Edit the current user's partner and profile details"

    argument :date_of_birth,
             String,
             required: false,
             description: "The partner's date of birth in YYYY-MM-DD format"
    argument :email,
             String,
             required: false,
             description: "The partner's email address"
    argument :first_name,
             String,
             required: false,
             description: "The partner's first name"
    argument :legal_first_name,
             String,
             required: false,
             description: "The partner's legal first name"
    argument :last_name,
             String,
             required: false,
             description: "The partner's last name"
    argument :phone_number,
             String,
             required: false,
             description: "The partner's phone number"
    argument :ssn,
             String,
             required: false,
             description: "The partner's social security number"
    argument :ssn_token,
             String,
             required: false,
             description: 'Tokenized value for SSN'
    argument :ssn_last_4, String, required: false

    # Address & Verification
    argument :city, String, required: false, description: "The partner's city"
    argument :state, String, required: false, description: "The partner's state"
    argument :street_address_1,
             String,
             required: false,
             description: "The partner's street address"
    argument :street_address_2,
             String,
             required: false,
             description: "The partner's street address 2"
    argument :zipcode,
             String,
             required: false,
             description: "The partner's zipcode"
    argument :skip_address_verify,
             Boolean,
             required: false,
             description: 'If we should skip address verification'
    argument :mailing_city, String, required: false
    argument :mailing_skip_address_verify, Boolean, required: false
    argument :mailing_state, String, required: false
    argument :mailing_street_address_1, String, required: false
    argument :mailing_street_address_2, String, required: false
    argument :mailing_zipcode, String, required: false

    field :user, Types::UserType, null: true, description: 'The updated partner'
    field :errors, [Types::ErrorType], null: true, description: 'Any errors'

    def resolve(**args)
      unless current_user
        return(
          OpenStruct.new(
            user: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      partner = current_user.onboarding_partner

      error = validation_error(args)
      return error if error

      errors = []

      pfm_updater =
        Users::PfmUserUpdater.new(
          user: partner,
          **{
            first_name: args[:first_name].presence,
            last_name: args[:last_name].presence,
            email: args[:email].presence,
            phone_number: args[:phone_number].presence
          }.compact
        )
      if pfm_updater.valid_params?
        pfm_updater.process
        log_event(
          name: 'pfm-partner-updated',
          source: 'Mutations::EditPartner',
          data: {
            updates: {
              first_name: args[:first_name],
              last_name: args[:last_name],
              email: args[:email],
              phone_number: args[:phone_number]
            }
          }
        )
      else
        errors =
          pfm_updater.errors.map do |e|
            error_response(e.keys.first, e.values.first)
          end
      end

      profile_updater =
        Users::ProfileUpdater.new(
          user: partner,
          params: {
            date_of_birth: args[:date_of_birth],
            legal_first_name:
              args[:legal_first_name]&.strip&.remove_smart_quotes,
            street_address_1: args[:street_address_1] || args[:street_address1],
            street_address_2: args[:street_address_2] || args[:street_address2],
            city: args[:city],
            state: args[:state],
            zipcode: args[:zipcode],
            mailing_city: args[:mailing_city],
            mailing_state: args[:mailing_state],
            mailing_street_address_1:
              args[:mailing_street_address_1] || args[:mailing_street_address1],
            mailing_street_address_2:
              args[:mailing_street_address_2] || args[:mailing_street_address2],
            mailing_zipcode: args[:mailing_zipcode],
            skip_address_verify: args[:skip_address_verify],
            ssn_last_4: args[:ssn_last_4],
            ssn_token: args[:ssn_token]
          }.compact
        )
      if profile_updater.valid_params? && errors.blank?
        profile_updater.process
      else
        errors +=
          profile_updater.errors.map do |e|
            error_response(e.keys.first, e.values.first)
          end
      end

      return OpenStruct.new(user: nil, errors: errors) if errors.present?

      partner.reload

      return OpenStruct.new(user: partner, errors: [])
    end

    def validation_error(args)
      unless current_user.onboarding_partner
        return(
          OpenStruct.new(
            user: nil,
            errors: [error_response('user', 'must have a partner')]
          )
        )
      end

      if current_user.onboarding_partner.last_person_application_external_id
        return(
          OpenStruct.new(
            user: nil,
            errors: [error_response('user', 'cannot do this')]
          )
        )
      end
    end
  end
end
