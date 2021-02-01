module Mutations
  module Admin
    class EditUserProfile < BaseMutation
      description 'edit DOB and or address on a user profile'

      argument :id, ID, required: true
      argument :date_of_birth, String, required: false
      argument :street_address_1, String, required: false
      argument :street_address_2, String, required: false
      argument :city, String, required: false
      argument :state, String, required: false
      argument :zipcode, String, required: false

      field :user, Types::UserType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(**args)
        to_update = {}
        unless current_admin
          return(
            OpenStruct.new(
              profile_update: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end
        user = User.find_by(id: args[:id]) if args[:id]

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
            log_event(
              name: 'edit-user-profile-failed',
              source: 'Mutations::EditUserProfile',
              data: {
                errors: [
                  error_response('street_address_1', 'is not a valid address')
                ]
              }
            )
            return(
              OpenStruct.new(
                user: user,
                errors: [
                  error_response('street_address_1', 'is not a valid address')
                ]
              )
            )
          end
        end

        if args[:street_address_1].present?
          to_update[:street_address_1] = args[:street_address_1]
        end
        if args[:street_address_2] != nil
          to_update[:street_address_2] = args[:street_address_2]
        end
        if args[:street_address1].present?
          to_update[:street_address_1] = args[:street_address1]
        end
        if args[:street_address2] != nil
          to_update[:street_address_2] = args[:street_address2]
        end
        if args[:city].present? &&
             args[:city].gsub(/[^0-9A-Za-z\s-]/, '') == args[:city]
          to_update[:city] = args[:city]
        end
        to_update[:state] = args[:state] if args[:state].present?
        to_update[:zipcode] = args[:zipcode].to_i if args[:zipcode].present?

        if args[:date_of_birth].present?
          to_update[:date_of_birth] = args[:date_of_birth]
        end

        user.profile.update(to_update) if to_update.keys.size > 0

        return OpenStruct.new(user: user, errors: [])
      end

      def args_includes_address?(args)
        (args[:street_address_1].present? || args[:street_address1].present?) &&
          args[:city].present? && args[:state].present? &&
          args[:zipcode].present?
      end
    end
  end
end
