module Resolvers
  module Admin
    class RevenueData < BaseResolver
      argument :reporting_month, GraphQL::Types::ISO8601Date, required: false

      type [Types::RevenueDataType], null: true

      def resolve(reporting_month: nil)
        return [] unless current_admin

        m =
          if reporting_month.is_a?(Date)
            reporting_month
          else
            reporting_month.present? ? Date.parse(reporting_month) : nil
          end

        if m.present?
          ::RevenueData.where(reporting_month: m.beginning_of_month)
        else
          ::RevenueData.all
        end
      end
    end
  end
end
