module Mutations
  class CreateInfoChangeRequest < BaseMutation
    description 'Record a users address change request'

    argument :street_address_1, String, required: false
    argument :street_address_2, String, required: false
    argument :city, String, required: false
    argument :state, String, required: false
    argument :zipcode, String, required: false

    argument :mailing_street_address_1, String, required: false
    argument :mailing_street_address_2, String, required: false
    argument :mailing_city, String, required: false
    argument :mailing_state, String, required: false
    argument :mailing_zipcode, String, required: false

    argument :apply_to, [String], required: false

    field :info_change_request, Types::InfoChangeRequestType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      city: nil,
      state: nil,
      street_address_1: nil,
      street_address_2: nil,
      zipcode: nil,
      mailing_city: nil,
      mailing_state: nil,
      mailing_street_address_1: nil,
      mailing_street_address_2: nil,
      mailing_zipcode: nil,
      apply_to: []
    )
      unless current_user.present?
        return(
          OpenStruct.new(
            info_change_request: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      # We aren't making changes here, just using existing validations
      profile_updater =
        ::Users::ProfileUpdater.new(
          user: current_user,
          params: {
            city: city,
            state: state,
            street_address_1: street_address_1,
            street_address_2: street_address_2,
            zipcode: zipcode,
            mailing_city: mailing_city,
            mailing_state: mailing_state,
            mailing_street_address_1: mailing_street_address_1,
            mailing_street_address_2: mailing_street_address_2,
            mailing_zipcode: mailing_zipcode,
            skip_address_verify: true
          }
        )

      unless profile_updater.valid_params?
        return(
          OpenStruct.new(
            info_change_request: nil,
            errors:
              profile_updater.errors.map do |e|
                error_response(e.keys.first, e.values.first)
              end
          )
        )
      end

      change_request =
        current_user.info_change_requests.create(
          city: city,
          state: state,
          street_address_1: street_address_1,
          street_address_2: street_address_2,
          zipcode: zipcode,
          mailing_city: mailing_city,
          mailing_state: mailing_state,
          mailing_street_address_1: mailing_street_address_1,
          mailing_street_address_2: mailing_street_address_2,
          mailing_zipcode: mailing_zipcode,
          apply_to: apply_to
        )
      if change_request
        OpenStruct.new(info_change_request: change_request, errors: [])
      else

      end
    end
  end
end
