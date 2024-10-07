module Resolvers
  module Admin
    class IncomingAchData < BaseResolver
      type Types::AdminIncomingAchDataPaginationType, null: true

      argument :account_id, ID, required: true
      argument :page, Integer, required: false
      argument :per_page, Integer, required: false

      def resolve(account_id:, page: 1, per_page: 25)
        return ::IncomingAchDatum.none unless current_admin

        account = ::Account.find_by(id: account_id)

        return ::IncomingAchDatum.none unless account

        AdminLog.create(
          action: self.class.name,
          params: {
            id: account_id
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )
        page_count = (::IncomingAchDatum.where(account:).count.to_f / per_page).ceil

        OpenStruct.new(
          incoming_ach_data: ::IncomingAchDatum
          .order(effective_date: :desc)
          .where(account:)
          .paginate(
            page:,
            per_page:
          ),
          page:,
          page_count:
        )
      end
    end
  end
end
