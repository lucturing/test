module Resolvers
  class OverviewComingUp < BaseResolver
    # Keep this in sync with the default limit in Mobile Overview or it wont get updates
    OVERVIEW_UI_DEFAULT_LIMIT = 4

    argument :limit, Integer, required: false
    argument :account_id, ID, required: false
    argument :days_of_lookout, Integer, required: false
    type Types::OverviewComingUpType, null: true

    def resolve(limit: nil, account_id: nil, days_of_lookout: nil)
      unless current_user
        return(
          OpenStruct.new(
            transfers: [],
            possible_transactions: [],
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      account =
        if account_id
          current_user.accounts.find_by(id: account_id)
        else
          current_user.main_account
        end

      xfers =
        ::Transfer
          .where(
            creator_id: [current_user.id, current_user.partner&.id].compact
          )
          .not_completed
          .order(:process_on)

      xfers = xfers.limit(limit) if limit

      range =
        if days_of_lookout
          Date.current..days_of_lookout.days.from_now.end_of_day
        else
          Date.current..account.bill_reserve_window_end
        end

      ptxs =
        if account
          account
            .possible_trans
            .not_expired
            .where(display_date: range)
            .order(:display_date)
        else
          PossibleTran.none
        end
      ptxs = ptxs.limit(limit) if limit

      OpenStruct.new(
        transfers: xfers.to_a,
        possible_transactions: ptxs,
        errors: []
      )
    end
  end
end
