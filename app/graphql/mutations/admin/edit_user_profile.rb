module Mutations
  module Admin
    class EditUserProfile < BaseMutation
      description 'edit user profile and pfm user attributes'

      argument :id, ID, required: true
      argument :anniversary, String, required: false
      argument :date_of_birth, String, required: false
      argument :street_address_1, String, required: false
      argument :street_address_2, String, required: false
      argument :city, String, required: false
      argument :state, String, required: false
      argument :zipcode, String, required: false
      argument :ssn, String, required: false

      # Pfm User attributes
      argument :first_name, String, required: false
      argument :legal_first_name, String, required: false
      argument :last_name, String, required: false
      argument :email, String, required: false
      argument :phone_number, String, required: false

      # required on jarvis for changing user information outside of a support session
      argument :note, String, required: false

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

        if args[:anniversary].present?
          if (
               begin
                 Date.parse(args[:anniversary])
               rescue ArgumentError
                 false
               end
             )
            to_update[:anniversary] = args[:anniversary]
          end
        end

        if args[:street_address_1].present?
          to_update[:street_address_1] = args[:street_address_1].strip
        end
        if args[:street_address_2] != nil
          to_update[:street_address_2] = args[:street_address_2].strip
        end
        if args[:street_address1].present?
          to_update[:street_address_1] = args[:street_address1].strip
        end
        if args[:street_address2] != nil
          to_update[:street_address_2] = args[:street_address2].strip
        end
        to_update[:city] = args[:city].strip if args[:city].present?
        to_update[:state] = args[:state].strip if args[:state].present?
        to_update[:zipcode] = args[:zipcode].strip if args[:zipcode].present?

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
        if args[:mailing_city].present? &&
             args[:mailing_city].gsub(/[^0-9A-Za-z\s-]/, '') ==
               args[:mailing_city].strip
          to_update[:mailing_city] = args[:mailing_city].strip
        end
        if args[:mailing_state].present? &&
             args[:mailing_state].gsub(/[^0-9A-Za-z\s-]/, '') ==
               args[:mailing_state].strip
          to_update[:mailing_state] = args[:mailing_state].strip
        end
        if args[:mailing_zipcode].present?
          to_update[:mailing_zipcode] = args[:mailing_zipcode].strip
        end

        if args[:ssn].present?
          ssn = args[:ssn]
          token_id = TokenId::Ssn.tokenize(ssn).id
          to_update[:ssn_token] = token_id
          to_update[:ssn_last_4] = ssn.to_s.last(4)
        end

        error = validation_error(args)
        return error if error

        if args[:note].present?
          to_update_pfm_user = {}

          if args[:legal_first_name].present?
            to_update[:legal_first_name] =
              convert_quotes(args[:legal_first_name].strip)
          end

          if args[:first_name].present?
            to_update_pfm_user[:first_name] =
              convert_quotes(args[:first_name].strip)
            to_update_first_name_timestamp = true
          end

          if args[:last_name].present?
            to_update_pfm_user[:last_name] =
              convert_quotes(args[:last_name].strip)
          end

          if args[:email].present? && user.email != args[:email].strip
            if PfmUser
                 .where(email: args[:email].strip)
                 .where.not(id: user.pfm_user.id)
                 .present?
              return(
                OpenStruct.new(
                  user: nil,
                  errors: [
                    error_response(
                      'email',
                      'That email address is already in-use.'
                    )
                  ]
                )
              )
            else
              if Invitation.unclaimed.where(email: args[:email].strip).exists?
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
                to_update_pfm_user[:email] = args[:email].strip
              end
            end
          end

          if args[:phone_number].present? &&
               user.phone_number != args[:phone_number].strip
            if PfmUser
                 .where(phone_number: args[:phone_number].strip)
                 .where.not(id: user.pfm_user_id)
                 .present?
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
              if Invitation
                   .unclaimed
                   .where(phone_number: args[:phone_number].strip)
                   .exists?
                return(
                  OpenStruct.new(
                    user: nil,
                    errors: [
                      error_response(
                        'phone_number',
                        'That phone number has an unclaimed invitation.'
                      )
                    ]
                  )
                )
              else
                to_update_pfm_user[:phone_number] = args[:phone_number].strip
              end
            end
          end

          if to_update_pfm_user.keys.present?
            unless user.pfm_user.update(to_update_pfm_user)
              return OpenStruct.new(user: user, errors: model_errors(user))
            end
          end

          if to_update.keys.present?
            unless profile.update(to_update)
              return OpenStruct.new(user: user, errors: model_errors(user))
            end
          end

          if profile.saved_change_to_address? ||
               profile.saved_change_to_mailing_address?
            profile.update(address_updated_at: Time.current)
            Users::UpdateTpAddressJob.perform_later(user_id: user.id)
          end

          if to_update_first_name_timestamp
            user.update(first_name_updated_at: Time.current)
          end

          AdminLog.create(
            action: 'Mutations::Admin::EditUserProfile',
            params: args,
            admin: current_admin,
            ip_address: context.dig(:log_params, :ip_address),
            browser: context.dig(:log_params, :browser),
            note: args[:note]
          )

          # IF there is a note, we hard return here if all is successful.
          return OpenStruct.new(user: user, errors: [])
        end

        # IF there is no note, we continue normal updates to profile only
        if to_update.keys.size > 0 && profile.update(to_update)
          if profile.saved_change_to_address? ||
               profile.saved_change_to_mailing_address?
            profile.update(address_updated_at: Time.current)
            Users::UpdateTpAddressJob.perform_later(user_id: user.id)
          end

          AdminLog.create(
            action: 'Mutations::Admin::EditUserProfile',
            params: args,
            admin: current_admin,
            ip_address: context.dig(:log_params, :ip_address),
            browser: context.dig(:log_params, :browser),
            note: args[:note]
          )
          OpenStruct.new(user: user, errors: [])
        else
          OpenStruct.new(user: user, errors: model_errors(user))
        end
      end

      def validation_error(args)
        if args[:first_name]
          unless valid_name?(convert_quotes(args[:first_name].strip))
            return(
              OpenStruct.new(
                user: nil,
                errors: [
                  error_response(
                    'first_name',
                    'Sorry, we only allow letters, apostrophes or dashes in your first name.'
                  )
                ]
              )
            )
          end
        end

        if args[:legal_first_name]&.present?
          unless valid_name?(convert_quotes(args[:legal_first_name].strip))
            return(
              OpenStruct.new(
                user: nil,
                errors: [
                  error_response(
                    'legal_first_name',
                    'Sorry, we only allow letters, apostrophes or dashes in your first name.'
                  )
                ]
              )
            )
          end
        end

        if args[:last_name]
          unless valid_name?(convert_quotes(args[:last_name].strip))
            return(
              OpenStruct.new(
                user: nil,
                errors: [
                  error_response(
                    'last_name',
                    'Sorry, we only allow letters, apostrophes or dashes in your last name.'
                  )
                ]
              )
            )
          end
        end
      end
    end
  end
end
