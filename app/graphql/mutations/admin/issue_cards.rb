module Mutations
  module Admin
    class IssueCards < BaseMutation
      argument :user_id, ID, required: true

      field :ok, Boolean, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(user_id:)
        unless current_admin.present?
          return(
            OpenStruct.new(
              ok: false, errors: [error_response('admin', 'must be logged in ')]
            )
          )
        end

        AdminLog.create(
          action: self.class.name,
          params: { id: user_id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        records = ::CardIssueRecord.where(user_id: user_id)

        if records.present?
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('card', 'records already exist')]
            )
          )
        end

        user = User.find_by(id: user_id)

        unless user.present?
          return(
            OpenStruct.new(
              ok: false, errors: [error_response('id', 'could not be found')]
            )
          )
        end

        user.main_account.issue_cards
        OpenStruct.new(ok: true, errors: [])
      end
    end
  end
end
