module Mutations
  module Admin
    class MarkAccountClosed < BaseMutation
      description 'Mark account as fully closed'

      argument :id,
               ID,
               required: true,
               description: 'The ID of the account the user wants to close'

      field :account, Types::AccountType, null: true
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

        account = Account.find_by(id: id)

        unless account
          return(
            OpenStruct.new(
              account: nil, errors: [error_response('id', 'could not be found')]
            )
          )
        end

        if account.closed_at || account.requested_close_at
          return OpenStruct.new(account: account, errors: [])
        end

        Accounts::Closer.new(account: account, admin: current_admin)
          .mark_closed(by: current_admin)

        AdminLog.create(
          action: 'Mutations::Admin::MarkAccountClosed',
          params: { id: id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        OpenStruct.new(account: account.reload, errors: [])
      end
    end
  end
end
