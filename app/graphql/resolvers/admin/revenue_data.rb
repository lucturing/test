module Resolvers
  module Admin
    class RevenueData < BaseResolver
      argument :id, ID, required: false

      type [Types::RevenueDataType], null: true

      def resolve(id: nil)
        return [] unless current_admin
        id.present? ? ::RevenueData.where(id: id) : ::RevenueData.all
      end
    end
  end
end
