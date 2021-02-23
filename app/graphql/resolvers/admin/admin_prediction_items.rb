module Resolvers
  module Admin
    class AdminPredictionItems < BaseResolver
      PER_PAGE = 50
      type Types::AdminPredictionItemPaginationType, null: true
      argument :account_id, ID, required: true
      argument :page, Integer, required: false

      def resolve(account_id:, page: 1)
        unless current_admin
          return(
            OpenStruct.new(predictive_items: PredictionItem.none, page_count: 1)
          )
        end

        AdminLog.create(
          action: 'Resolvers::Admin::AdminPredictionItems',
          params: { account_id: account_id },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
        )

        predictive_items = PredictionItem.where(account_id: account_id)
        OpenStruct.new(
          predictive_items:
            predictive_items.order(id: :desc).paginate(
              page: page, per_page: PER_PAGE
            ),
          page_count: (predictive_items.count.to_f / PER_PAGE).ceil
        )
      end
    end
  end
end
