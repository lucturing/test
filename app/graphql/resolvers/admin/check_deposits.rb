module Resolvers
  module Admin
    class CheckDeposits < BaseResolver
      PER_PAGE = 50
      type Types::AdminCheckDepositPaginationType, null: true

      argument :creator_id, ID, required: true
      argument :page, Integer, required: false

      def resolve(creator_id:, page: 1)
        unless current_admin
          return(
            OpenStruct.new(check_deposits: ::CheckDeposit.none, page_count: 1)
          )
        end
        AdminLog.create(
          action: 'Resolvers::Admin::CheckDeposits',
          params: { id: creator_id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )
        creator = ::User.find_by(id: creator_id)
        check_deposits =
          ::CheckDeposit.where(
            creator_id: [creator.id, creator.partner&.id].compact
          )

        OpenStruct.new(
          check_deposits:
            check_deposits.paginate(page: page, per_page: PER_PAGE),
          page_count: (check_deposits.count.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end
