module Mutations
  module Admin
    class EditClosureReason < BaseMutation
      description 'Edit an accounts closure reason'

      argument :id, ID, required: true
      argument :reason, String, required: true

      field :account, Types::AdminAccountType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, reason:)
        unless current_admin.present?
          return(
            OpenStruct.new(
              account: Account.none,
              errors: [error_response('admin', 'must be logged in')]
            )
          )
        end

        AdminLog.create(
          action: 'Mutations::Admin::AdminEditClosureReason',
          params: { id: id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        account = Account.find_by(id: id)

        unless account.present?
          return(
            OpenStruct.new(
              account: Account.none,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end

        unless reason.present?
          return(
            OpenStruct.new(
              account: Account.none,
              errors: [error_response('reason', 'was not provided')]
            )
          )
        end

        a.update(closure_reason: reason)

        OpenStruct.new(account: account.reload, errors: [])
      end
    end
  end
end
