module Resolvers
  class OverviewComingUp < BaseResolver
    # Keep this in sync with the default limit in Mobile Overview or it wont get updates
    OVERVIEW_UI_DEFAULT_LIMIT = 4

    argument :limit, Integer, required: false
    argument :account_id, ID, required: false
    type Types::OverviewComingUpType, null: true

    def resolve(limit: nil, account_id: nil)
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

      ptxs =
        if account
          account
            .possible_trans
            .not_expired
            .where(display_date: Date.current..account.bill_reserve_window_end)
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
