module Mutations
  module Admin
    class ReverseAccountClosure < BaseMutation
      description 'Mark account as fully closed'

      argument :id,
               ID,
               required: true,
               description: 'The ID of the account the user wants to close'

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

        Accounts::Closer.new(account: account, by: current_admin)
          .reverse_closure

        AdminLog.create(
          action: 'Mutations::Admin::ReverseAccountClosure',
          params: {
            id: id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        OpenStruct.new(account: account.reload, errors: [])
      end
    end
  end
end
