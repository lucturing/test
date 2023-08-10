module Resolvers
  module Admin
    class Households < BaseResolver
      PER_PAGE = 50

      argument :ids, [ID], required: false
      argument :page, Integer, required: false

      type Types::AdminGenericPaginationType, null: true

      def resolve(ids: [], page: 1)
        unless current_admin
          return(
            OpenStruct.new(
              results: ::Household.none,
              page_count: 1,
              total_count: 0
            )
          )
        end

        households = ::Household.all.order(created_at: :desc)

        OpenStruct.new(
          results: households.paginate(page: page, per_page: PER_PAGE),
          page_count: (households.count.to_f / PER_PAGE).ceil,
          total_count: households.count
        )
      end
    end
  end
end
