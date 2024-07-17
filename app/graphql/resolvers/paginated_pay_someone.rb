module Resolvers
  class PaginatedPaySomeone < BaseResolver
    argument :filter,
             String,
             required: false,
             description: 'The filtering of upcoming, pending, vs historical'
    argument :account_id, ID, required: false
    argument :page, Integer, required: false
    argument :per_page, Integer, required: false

    type Types::PaySomeonePaginationType, null: true

    def resolve(filter: 'upcoming', account_id: nil, page: 1, per_page: 100)
      unless current_user
        return OpenStruct.new(
          page: 1,
          per_page:,
          total: 0,
          payments: Transfer.none
        )
      end

      account = current_user.accounts.find_by(id: account_id)

      query = ::PaySomeone::Query.new(
        user: current_user,
        account:,
        filter:,
        include_zeta_pay: true
      )

      OpenStruct.new(
        page:,
        per_page:,
        total: query.full_results.count,
        payments: query.results.paginate(page:, per_page:)
      )
    end
  end
end
