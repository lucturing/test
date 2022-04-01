module Mutations
  module Admin
    class EditBankLock < BaseMutation
      description 'Lock or unlock an account at the bank level'

      argument :account_id, ID, required: true
      argument :status,
               Types::Enum::BankLockType,
               required: true,
               description: 'Status that represents the action to occur'
      argument :reason,
               Types::Enum::BankLockReasonType,
               required: false,
               description: 'The reason for bank lock'

      field :account, Types::AdminAccountType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(account_id:, status:, reason: nil)
        unless current_admin
          return(
            OpenStruct.new(
              account: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        account = Account.find_by(id: account_id)

        unless account.present?
          return(
            OpenStruct.new(
              account: nil,
              errors: [error_response('account', 'could not be found')]
            )
          )
        end

        AdminLog.create(
          action: 'Mutations::Admin::EditBankLock',
          params: {
            account_id: account.id,
            status: status,
            reason: reason
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        locker = Accounts::Locker.new(account: account)

        if status == 'lock'
          unless reason.in?(Account::BANK_LOCK_REASONS)
            return(
              OpenStruct.new(
                account: nil,
                errors: [
                  error_response('reason', 'is not an acceptable reason')
                ]
              )
            )
          end

          unless !account.tp_locked
            return(
              OpenStruct.new(
                account: nil,
                errors: [error_response('account', 'is already locked')]
              )
            )
          end
          locker.request_bank_lock(reason: reason)
        elsif status == 'unlock'
          unless account.tp_locked
            return(
              OpenStruct.new(
                account: nil,
                errors: [error_response('account', 'is already unlocked')]
              )
            )
          end
          locker.request_bank_unlock
        end

        message =
          "#{current_admin.first_name} requested a bank #{status} on account ##{account_id}"
        SystemLog.create(
          creator: current_admin,
          context: 'admin_action',
          event: 'admin_edit_bank_lock',
          object: account,
          message: message,
          data: {
            account_id: account_id
          }
        )

        OpenStruct.new(account: account.reload, errors: [])
      end
    end
  end
end
