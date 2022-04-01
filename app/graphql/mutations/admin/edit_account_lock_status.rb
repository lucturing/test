module Mutations
  module Admin
    class EditAccountLockStatus < BaseMutation
      description 'Edit an accounts lock status to override Radius'

      argument :id, ID, required: true
      argument :locked, Boolean, required: true
      argument :lock_type, String, required: false
      argument :reason, String, required: false

      field :account, Types::AdminAccountType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:, locked:, reason: nil, lock_type: nil)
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
          params: {
            id: id,
            locked: locked
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        account = ::Account.find_by(id: id)

        unless account
          return(
            OpenStruct.new(
              account: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end

        if locked
          Accounts::Locker.new(
            account: account,
            lock_type: lock_type,
            reason: reason
          ).lock
          message =
            "#{current_admin.first_name} issued a #{lock_type} on account ##{id}"
        elsif !locked
          Accounts::Locker.new(account: account).unlock
          message = "#{current_admin.first_name} unlocked account ##{id}"
        end

        SystemLog.create(
          creator: current_admin,
          context: 'admin_action',
          event: 'admin_edit_bank_lock',
          object: account,
          message: message,
          data: {
            account_id: id
          }
        )

        OpenStruct.new(account: account.reload, errors: [])
      end
    end
  end
end
