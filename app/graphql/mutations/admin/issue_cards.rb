module Mutations
  module Admin
    class IssueCards < BaseMutation
      argument :account_id, ID, required: true
      argument :override_active_check, Boolean, required: false

      field :card_records, [Types::AdminCardIssueRecordType], null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(account_id:, override_active_check: false)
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
            id: account_id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        account = ::Account.find_by(id: account_id)

        unless account.present?
          return(
            OpenStruct.new(
              card_records: nil,
              errors: [error_response('id', 'could not be found')]
            )
          )
        end

        records = ::CardIssueRecord.where(account_id: account_id)

        if records.present?
          return(
            OpenStruct.new(
              card_records: nil,
              errors: [error_response('card', 'records already exist')]
            )
          )
        end

        if override_active_check
          issuer =
            account.users.map do |user|
              Cards::IssuanceRecorder.new(
                user: user,
                account: account,
                skip_notifications: skip_notifications,
                override_active_check: override_active_check
              )
              issuer.issue_new_card
            end
        else
          account.issue_cards
        end

        if account.cards_issued_at.present?
          return(
            OpenStruct.new(card_records: account.card_issue_records, errors: [])
          )
        else
          return(
            OpenStruct.new(
              card_records: nil,
              errors: [error_response('card', 'issue failed')]
            )
          )
        end
      end
    end
  end
end
