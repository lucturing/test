module Mutations
  module Admin
    class AssignConcierge < BaseMutation
      description 'Assign a concierge to users'

      argument :id, ID, required: true
      argument :user_ids, [ID], required: true

      field :users, [Types::AdminUserType], null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, user_ids:)
        unless current_admin
          return(
            OpenStruct.new(
              users: nil, errors: [error_response('admin', 'must be logged in')]
            )
          )
        end

        AdminLog.create(
          action: 'Mutations::Admin::AssignConcierge',
          params: { id: id, user_ids: user_ids },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        users = User.where(id: user_ids)
        users.map { |user| user.update(concierge_id: id) }

        OpenStruct.new(users: users, errors: [])
      end
    end
  end
end
