module Resolvers
  class OverviewComingUp < BaseResolver
    # Keep this in sync with the default limit in Mobile Overview or it wont get updates
    OVERVIEW_UI_DEFAULT_LIMIT = 4

    argument :limit, Integer, required: false
    type Types::OverviewComingUpType, null: true

    def resolve(limit: nil)
      unless current_user
        return(
          OpenStruct.new(
            transfers: [],
            possible_transactions: [],
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      xfers =
        ::Transfer.where(
          creator_id: [current_user.id, current_user.partner&.id].compact
        ).not_completed.order(:process_on)

      xfers = xfers.limit(limit) if limit

      ptxs =
        if current_user.main_account
          current_user.main_account.possible_trans.not_expired.where(
            display_date: Date.today..14.days.from_now.to_date
          ).order(:display_date)
        else
          PossibleTran.none
        end
      ptxs = ptxs.limit(limit) if limit

      OpenStruct.new(
        transfers: xfers.to_a, possible_transactions: ptxs, errors: []
      )
    end
  end
end
