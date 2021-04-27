module Resolvers
  module Admin
    class CardIssueRecords < BaseResolver
      type [Types::AdminCardIssueRecordType], null: true

      argument :user_id, ID, required: true

      def resolve(user_id:)
        return ::CardIssueRecord.none unless current_admin

        AdminLog.create(
          action: 'Resolvers::Admin::CardIssueRecords',
          params: { id: user_id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser)
        )

        records = ::CardIssueRecord.where(user_id: user_id)
      end
    end
  end
end
