module Mutations
  module Admin
    class EditUserCardMaximum < BaseMutation
      graphql_name 'AdminEditUserCardMaximum'
      description 'edit how many active cards a user can have at once'

      argument :id, ID, required: true
      argument :active_card_limit_override, Integer, required: false
      argument :clear_active_card_limit_override, Boolean, required: false

      field :user, Types::AdminUserType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        id:,
        active_card_limit_override: nil,
        clear_active_card_limit_override: nil
      )
        unless current_admin
          return(
            OpenStruct.new(
              user: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        unless id.present?
          return(
            OpenStruct.new(
              user: nil,
              errors: [error_response('id', 'must be provided')]
            )
          )
        end

        user = User.find_by(id: id)

        unless user
          return(
            OpenStruct.new(
              user: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end

        recent_activity_msg = ''

        if active_card_limit_override.present?
          user.update(active_card_limit_override: active_card_limit_override)
          recent_activity_msg =
            "#{current_admin.first_name} updated the maximum active card count for User ##{user.id} to #{active_card_limit_override}"
        elsif clear_active_card_limit_override.present?
          user.update(active_card_limit_override: nil)
          recent_activity_msg =
            "#{current_admin.first_name} cleared the maximum active card count override for User ##{user.id}"
        else
          # ain't nothin' to do here
          return OpenStruct.new(user: user, errors: [])
        end

        if user.errors.present?
          return OpenStruct.new(user: nil, errors: model_errors(user))
        end

        AdminLog.create(
          action: self.class.name,
          params: {
            id: id,
            active_card_limit_override: active_card_limit_override,
            clear_active_card_limit_override: clear_active_card_limit_override
          }.compact,
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        SystemLog.create(
          context: 'admin_action',
          event: 'admin_edit_user_card_maximum',
          message: recent_activity_msg,
          source: user,
          data: {
            id: id,
            active_card_limit_override: active_card_limit_override,
            clear_active_card_limit_override: clear_active_card_limit_override
          }.compact,
          creator: current_admin
        )

        OpenStruct.new(user: user.reload, errors: [])
      end
    end
  end
end
