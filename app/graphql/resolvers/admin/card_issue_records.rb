module Resolvers
  module Admin
    class CardIssueRecords < BaseResolver
      type [Types::AdminCardIssueRecordType], null: true

      argument :account_id, ID, required: true

      def resolve(account_id:)
        return ::CardIssueRecord.none unless current_admin

        AdminLog.create(
          action: 'Resolvers::Admin::CardIssueRecords',
          params: { id: account_id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        records = ::CardIssueRecord.where(account_id: account_id)
      end
    end
  end
end
