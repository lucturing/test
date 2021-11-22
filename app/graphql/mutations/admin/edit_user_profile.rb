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
      argument :ssn, String, required: false

      # Mailing Address
      argument :mailing_city, String, required: false
      argument :mailing_state, String, required: false
      argument :mailing_street_address_1, String, required: false
      argument :mailing_street_address_2, String, required: false
      argument :mailing_zipcode, String, required: false

      field :user, Types::UserType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(**args)
        to_update = {}
        unless current_admin
          return(
            OpenStruct.new(
              user: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        unless args[:id].present?
          return(
            OpenStruct.new(
              user: nil,
              errors: [error_response('id', 'must be provided')]
            )
          )
        end

        user = User.find_by(id: args[:id])
        profile = user&.profile

        unless user
          return(
            OpenStruct.new(
              user: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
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
        if args[:city].present? && to_update[:city] = args[:city]
        end
        to_update[:state] = args[:state] if args[:state].present?
        to_update[:zipcode] = args[:zipcode] if args[:zipcode].present?

        if args[:date_of_birth].present?
          if (
               begin
                 Date.parse(args[:date_of_birth])
               rescue ArgumentError
                 false
               end
             )
            to_update[:date_of_birth] = args[:date_of_birth]
          end
        end

        if args[:mailing_street_address_1].present?
          to_update[:mailing_street_address_1] = args[:mailing_street_address_1]
        end
        if args[:mailing_street_address_2] != nil
          to_update[:mailing_street_address_2] = args[:mailing_street_address_2]
        end
        if args[:mailing_street_address1].present?
          to_update[:mailing_street_address_1] = args[:mailing_street_address1]
        end
        if args[:mailing_street_address2] != nil
          to_update[:mailing_street_address_2] = args[:mailing_street_address2]
        end
        if args[:mailing_city].present? &&
             args[:mailing_city].gsub(/[^0-9A-Za-z\s-]/, '') ==
               args[:mailing_city]
          to_update[:mailing_city] = args[:mailing_city]
        end
        if args[:mailing_state].present? &&
             args[:mailing_state].gsub(/[^0-9A-Za-z\s-]/, '') ==
               args[:mailing_state]
          to_update[:mailing_state] = args[:mailing_state]
        end
        if args[:mailing_zipcode].present?
          to_update[:mailing_zipcode] = args[:mailing_zipcode]
        end

        if args[:ssn].present?
          ssn = args[:ssn]
          token_id = TokenId::Ssn.tokenize(ssn).id
          to_update[:ssn_token] = token_id
          to_update[:ssn_last_4] = ssn.to_s.last(4)
        end

        if to_update.keys.size > 0 && profile.update(to_update)
          if profile.saved_change_to_address? ||
               profile.saved_change_to_mailing_address?
            Users::UpdateTpAddressJob.perform_later(user_id: user.id)
          end

          AdminLog.create(
            action: 'Mutations::Admin::EditUserProfile',
            params: args,
            admin: current_admin,
            ip_address: context.dig(:log_params, :ip_address),
            browser: context.dig(:log_params, :browser)
          )
          OpenStruct.new(user: user, errors: [])
        else
          OpenStruct.new(user: user, errors: model_errors(user))
        end
      end
    end
  end
end
