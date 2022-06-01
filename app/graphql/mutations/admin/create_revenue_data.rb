module Mutations
  module Admin
    class CreateRevenueData < BaseMutation
      argument :reporting_month, GraphQL::Types::ISO8601Date, required: true
      argument :gross_interchange_in_cents, Integer, required: false
      argument :interest_in_cents, Integer, required: false
      argument :net_interchange_in_cents, Integer, required: false
      argument :offers_affiliate_revenue_in_cents, Integer, required: false
      argument :offers_conversion_count, Integer, required: false
      argument :offers_payout_price_in_cents, Integer, required: false
      argument :processing_volume_in_cents, Integer, required: false
      argument :paid_ad_spend_in_cents, Integer, required: false
      argument :zeta_interchange_in_cents, Integer, required: false

      field :revenue_data, Types::RevenueDataType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(reporting_month:, **args)
        unless current_admin
          return(
            OpenStruct.new(
              revenue_data: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        m =
          if reporting_month.is_a?(Date)
            reporting_month
          else
            reporting_month.present? ? Date.parse(reporting_month) : nil
          end
        revenue_data =
          ::RevenueData
            .find_or_initialize_by(reporting_month: m&.beginning_of_month)
            .tap { |record| record&.update(args) }

        if revenue_data.persisted?
          AdminLog.create(
            action: self.class.name,
            params: {
              reporting_month: m,
              **args
            },
            admin: current_admin,
            ip_address: context.dig(:log_params, :ip_address),
            browser: context.dig(:log_params, :browser)
          )

          OpenStruct.new(revenue_data: revenue_data, errors: [])
        else
          OpenStruct.new(revenue_data: nil, errors: model_errors(revenue_data))
        end
      end
    end
  end
end
