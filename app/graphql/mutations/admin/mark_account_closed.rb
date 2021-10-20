module Mutations
  module Admin
    class MarkAccountClosed < BaseMutation
      description 'Mark account as fully closed'

      argument :id,
               ID,
               required: true,
               description: 'The ID of the account the user wants to close'
      argument :initiated_by,
               String,
               required: false,
               description:
                 'The record of the party who initiated the account closure'
      argument :closure_reason,
               String,
               required: false,
               description: 'The reason this account is being closed'
      argument :conversation_id,
               ID,
               required: false,
               description: 'The id of the conversation that requested closure'
      argument :close_now,
               Boolean,
               required: false,
               description:
                 'The indicator to close the account without marking it pending'

      field :account, Types::AdminAccountType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        id:,
        close_now: false,
        initiated_by: nil,
        closure_reason: nil,
        conversation_id: nil
      )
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

        return OpenStruct.new(account: account, errors: []) if account.closed_at

        if close_now?
          account.update(
            closure_reason: closure_reason,
            closure_initiated_by: initiated_by
          )
        end

        by =
          if conversation_id
            Conversation
              .find(conversation_id)
              .comments
              .order(:created_at)
              .first
              .creator
          else
            current_admin
          end

        Accounts::Closer.new(account: account, by: by).mark_closed

        AdminLog.create(
          action: 'Mutations::Admin::MarkAccountClosed',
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
