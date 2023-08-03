module Mutations
  module Admin
    class IssueNewCard < BaseMutation
      argument :account_id,
               ID,
               required: true,
               description: 'The ID of the account to issue a new card to'
      argument :user_id,
               ID,
               required: true,
               description: 'The ID of the user whose card is being replaced'
      argument :override_active_check,
               Boolean,
               required: false,
               description:
                 'Whether to override the checks and balances when issuing a card'
      argument :skip_notifications,
               Boolean,
               required: false,
               description: 'Whether to alert the user or not'
      argument :fee_override_reason,
               String,
               required: false,
               description:
                 'If theres a CX reason that we want to force override any fees'

      field :card_record, Types::AdminCardIssueRecordType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(
        account_id:,
        user_id:,
        override_active_check: false,
        skip_notifications: true,
        fee_override_reason: nil
      )
        unless current_admin.present?
          return(
            OpenStruct.new(
              card_records: nil,
              errors: [error_response('admin', 'must be logged in')]
            )
          )
        end

        AdminLog.create(
          action: self.class.name,
          params: {
            id: account_id,
            user_id: user_id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        account = ::Account.find_by(id: account_id)

        unless account.present?
          return(
            OpenStruct.new(
              card_record: nil,
              errors: [error_response('account_id', 'could not be found')]
            )
          )
        end

        user = account.users.find_by(id: user_id)

        unless user.present?
          return(
            OpenStruct.new(
              card_record: nil,
              errors: [error_response('user_id', 'could not be found')]
            )
          )
        end

        fee_code_deriver =
          Cards::FeeCodeDeriver.new(
            account: account,
            user: user,
            override_fees: fee_override_reason.present?
          )
        recorder =
          Cards::IssuanceRecorder.new(
            user: user,
            account: account,
            skip_notifications: true,
            override_active_check: override_active_check,
            skip_auto_enqueue: true,
            card_product:
              CardProduct.default_physical(
                bank_client: account.bank_client,
                account_type: account.account_type
              ),
            fee_code: fee_code_deriver.fee_code,
            fee_override_reason:
              fee_override_reason.present? ? fee_override_reason : nil
          )

        cir = recorder.issue_new_card

        unless recorder.errors.empty? && cir.present?
          return(
            OpenStruct.new(
              card_record: nil,
              errors: [error_response('error', recorder.errors)]
            )
          )
        end

        issuer =
          Cards::Issuer.new(
            card_issue_record: cir,
            override_active_check: override_active_check
          )

        issuer.process

        if cir.card_id.present?
          return OpenStruct.new(card_record: cir.reload, errors: [])
        else
          return(
            OpenStruct.new(
              card_record: nil,
              errors: [error_response('card', 'was not issued')]
            )
          )
        end
      end
    end
  end
end
