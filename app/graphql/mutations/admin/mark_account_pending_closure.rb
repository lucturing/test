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
      argument :initiated_by,
               String,
               required: true,
               description: 'The party that requested the closure'
      argument :admin_confirms_balance_adjustment,
               Boolean,
               required: false,
               description: 'Whether to run a charge off or not'
      argument :losses,
               [Types::Input::LossRecordInputType],
               required: false,
               description: 'Records of loss the account has experienced'

      field :account, Types::AdminAccountType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        id:,
        initiated_by:,
        closure_reason:,
        possible_close_date: nil,
        conversation_id: nil,
        admin_confirms_balance_adjustment: false,
        losses: []
      )
        unless current_admin
          return(
            OpenStruct.new(
              account: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        AdminLog.create(
          action: 'Mutations::Admin::MarkAccountPendingClosure',
          params: {
            id: id,
            possible_close_date: possible_close_date,
            closure_reason: closure_reason,
            initiated_by: initiated_by
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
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

        if account.last_current_balance != 0 &&
             !admin_confirms_balance_adjustment
          return(
            OpenStruct.new(
              account: nil,
              errors: [
                error_response(
                  'balance_confirmation',
                  'You must agree to the balance modification for this account to be closed'
                )
              ]
            )
          )
        end

        if account.closed_at || account.close_requested_at
          return OpenStruct.new(account: account, errors: [])
        end

        if conversation_id
          convo = Conversation.find(conversation_id)
          eligible_account_ids =
            convo.users.map(&:accounts).flatten.map(&:id).uniq
          unless id.to_i.in?(eligible_account_ids)
            return(
              OpenStruct.new(
                account: nil,
                errors: [
                  error_response(
                    'id',
                    'could not be closed by this conversation'
                  )
                ]
              )
            )
          end
        end

        by =
          if conversation_id
            convo = Conversation.find_by(id: conversation_id)
            first_user_comment =
              if convo
                convo
                  .comments
                  .where(creator_type: 'User')
                  .order(:created_at)
                  .first
              else
                nil
              end
            first_user_comment ? first_user_comment&.creator : current_admin
          else
            current_admin
          end

        Accounts::Closer
          .new(
            account: account,
            by: by,
            conversation_id: conversation_id,
            cx_admin: current_admin
          )
          .mark_pending_closure(
            possible_close_date: possible_close_date,
            closure_reason: closure_reason,
            initiated_by: initiated_by
          )

        if losses.present?
          loss_records =
            losses.map do |params|
              account
                .loss_records
                .find_or_initialize_by(category: params[:category])
                .update!(loss_in_cents: params[:loss_in_cents])
            end
        end

        if initiated_by == 'fraud' || initiated_by == 'fraud with charge off'
          Fraud::CounterpartyBlacklister.new(account: account).process
        end

        message = "#{current_admin.first_name} requested account closure"
        SystemLog.create(
          context: 'admin_action',
          event: 'mark_account_pending_closure',
          message: message,
          object: account,
          data: {
            account_id: id
          }
        )

        OpenStruct.new(account: account.reload, errors: [])
      end
    end
  end
end
