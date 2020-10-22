module Mutations
  module Admin
    class EditAccountLockStatus < BaseMutation
      description 'Edit an accounts lock status to override Radius'

      argument :id, ID, required: true
      argument :locked, Boolean, required: true

      field :account, Types::AdminAccountType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, locked:)
        unless current_admin
          return(
            OpenStruct.new(
              account: nil,
              errors: [error_response('admin', 'must be logged in')]
            )
          )
        end

        AdminLog.create(
          action: 'Mutations::Admin::AdminEditAccountLockStatus',
          params: { id: id, locked: locked },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        account = Account.find_by(id: id)

        unless account
          return(
            OpenStruct.new(
              account: nil, errors: [error_response('id', 'could not be found')]
            )
          )
        end

        if locked && account.tp_locked
          return(
            OpenStruct.new(
              account: nil, errors: [error_response('id', 'is already locked')]
            )
          )
        elsif !locked && !account.tp_locked
          return(
            OpenStruct.new(
              account: nil,
              errors: [error_response('id', 'is already unlocked')]
            )
          )
        elsif locked && !account.tp_locked
          Accounts::Locker.new(account: account).unlock
        elsif !locked && account.tp_locked
          Accounts::Locker.new(account: account).lock
        end

        OpenStruct.new(account: account.reload, errors: [])
      end
    end
  end
end
