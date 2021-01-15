module Resolvers
  class OverviewComingUp < BaseResolver
    argument :limit, Integer, required: false
    type Types::OverviewComingUpType, null: true

    def resolve(limit: 4)
      unless current_user
        return(
          OpenStruct.new(
            transfers: [],
            transactions: [],
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      xfers =
        ::Transfer.where(
          creator_id: [current_user.id, current_user.partner&.id].compact
        ).not_completed.order(:process_at)

      xfers = xfers.limit(limit) if limit

      trans =
        ::Transactions::FilteredQuery.new(
          user: current_user, from: Date.today, to: 1.month.from_now.end_of_day
        ).transactions

      trans = trans.limit(limit) if limit

      OpenStruct.new(transfers: xfers, transactions: trans, errors: [])
    end
  end
end
