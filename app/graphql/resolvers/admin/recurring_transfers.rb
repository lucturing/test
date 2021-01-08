module Resolvers
  module Admin
    class RecurringTransfers < BaseResolver
      PER_PAGE = 50
      type Types::AdminRecurringTransfersPaginationType, null: true

      argument :user_id, ID, required: true
      argument :page, Integer, required: false

      def resolve(user_id:, page: nil)
        return nil unless current_admin

        user = ::User.find_by(id: user_id)
        AdminLog.create(
          action: 'Resolvers::Admin::RecurringTransfers',
          params: { id: user_id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )
        rt =
          RecurringTransfer.where(
            creator_id: [user.id, user.partner&.id].compact
          )
        OpenStruct.new(
          recurring_transfers: rt.paginate(page: page, per_page: PER_PAGE),
          page_count: (rt.count.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end
