module Mutations
  module Admin
    class MarkAccountPendingClosure < BaseMutation
      description 'Mark account as pending being closed'

      argument :id,
               ID,
               required: true,
               description: 'The ID of the account the user wants to close'
      argument :possible_close_date,
               String,
               required: false,
               description: 'A date this account might close by'
      argument :closure_reason,
               String,
               required: true,
               description: 'The reason this account is being closed'
      argument :conversation_id,
               ID,
               required: false,
               description: 'The id of the conversation that requested closure'

      field :account, Types::AdminAccountType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        id:, possible_close_date: nil, closure_reason:, conversation_id: nil
      )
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

        if account.closed_at || account.close_requested_at
          return OpenStruct.new(account: account, errors: [])
        end

        Accounts::Closer.new(
          account: account,
          by:
            if conversation_id
              Conversation.find(conversation_id).comments.order(:created_at)
                .first.creator
            else
              current_admin
            end
        ).mark_pending_closure(
          possible_close_date: possible_close_date,
          closure_reason: closure_reason
        )

        AdminLog.create(
          action: 'Mutations::Admin::MarkAccountPendingClosure',
          params: {
            id: id,
            possible_close_date: possible_close_date,
            closure_reason: closure_reason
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
