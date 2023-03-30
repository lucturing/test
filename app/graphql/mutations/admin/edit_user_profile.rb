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

      argument :is_cab, Boolean, required: false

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

        recent_activity = []
        errors = []

        if args[:note].present?
          pfm_updater =
            Users::PfmUserUpdater.new(
              user: user,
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
        end

        profile_updater =
          Users::ProfileUpdater.new(
            user: user,
            params: {
              anniversary: args[:anniversary],
              date_of_birth: args[:date_of_birth],
              legal_first_name:
                args[:legal_first_name]&.strip&.remove_smart_quotes,
              street_address_1:
                args[:street_address_1] || args[:street_address1],
              street_address_2:
                args[:street_address_2] || args[:street_address2],
              city: args[:city],
              state: args[:state],
              zipcode: args[:zipcode],
              mailing_city: args[:mailing_city],
              mailing_state: args[:mailing_state],
              mailing_street_address_1:
                args[:mailing_street_address_1] ||
                  args[:mailing_street_address1],
              mailing_street_address_2:
                args[:mailing_street_address_2] ||
                  args[:mailing_street_address2],
              mailing_zipcode: args[:mailing_zipcode],
              skip_address_verify: true,
              ssn_last_4: args[:ssn]&.to_s&.last(4),
              ssn_token:
                (TokenId::Ssn.tokenize(args[:ssn]) if args[:ssn].present?)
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

        AdminLog.create(
          action: 'Mutations::Admin::EditUserProfile',
          params: deep_redact(args),
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          note: args[:note]
        )

        user.update(is_cab: args[:is_cab]) if !args[:is_cab].nil?

        updated_fields =
          args
            .except(:note)
            .compact
            .keys
            .map(&:to_s)
            .map(&:humanize)
            .map(&:titleize)
            .to_sentence
        recent_activity_msg =
          "#{current_admin.first_name} updated the following fields on #{user.first_name}'s profile: #{updated_fields}"

        SystemLog.create(
          context: 'admin_action',
          event: 'admin_edit_user_profile',
          message: recent_activity_msg,
          object: user,
          data: {
            **deep_redact(args)
          },
          creator: current_admin
        )

        OpenStruct.new(user: user.reload, errors: [])
      rescue TokenId::Ssn::TokenIdError
        OpenStruct.new(
          user: nil,
          errors: [error_response('ssn', 'Encountered an error tokenizing SSN')]
        )
      end

      def deep_redact(value)
        if value.is_a?(Hash)
          value.each do |k, v|
            if v.is_a?(Hash)
              value[k] = deep_redact(v)
            elsif k.match?(/ssn/i)
              value[k] = 'REDACTED'
            else
              value[k] = v
            end
          end
        end
        value
      end
    end
  end
end
