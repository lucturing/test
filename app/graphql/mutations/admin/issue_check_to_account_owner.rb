module Mutations
  module Admin
    class IssueCheckToAccountOwner < BaseMutation
      description 'Issues a check for the remaining balance of an account to the account owner'

      argument :id,
               ID,
               required: true,
               description: 'The ID of the account to liquidate'

      field :account, Types::AdminAccountType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(id:)
        unless current_admin
          return(
            OpenStruct.new(
              account: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        account = ::Account.find_by(id: id)

        unless account
          return(
            OpenStruct.new(
              account: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end

        if account.closed_at?
          return(
            OpenStruct.new(
              account: account,
              errors: [error_response('account', 'is already closed')]
            )
          )
        end

        Accounts::IssueCheckForClosing.new(
          account: account,
          force_unlock: true,
          by: current_admin
        ).process

        AdminLog.create(
          action: self.class.name,
          params: {
            id: id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        OpenStruct.new(account: account.reload, errors: [])
      rescue Accounts::IssueCheckForClosing::Error => e
        OpenStruct.new(
          account: account,
          errors: [error_response('account', e.message)]
        )
      end
    end
  end
end
