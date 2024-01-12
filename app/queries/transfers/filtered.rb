module Transfers
  class Filtered
    attr_reader :user, :filter, :account

    delegate :user_ids, to: :account

    def initialize(user:, filter:, account:)
      @user = user
      @filter = filter
      @account = account
    end

    def transfers
      return Transfer.none unless user

      if filter == 'current_and_future'
        unprocessed_future_xfers
      elsif filter == 'history'
        completed_transfers
      elsif filter == 'pending'
        pending_transfers
      else
        Transfer.none
      end
    end

    def unprocessed_future_xfers
      ::Transfer
        .where(
          account: account,
          creator_id: user_ids,
          status: %w[hold pending processing]
        )
        .where.not(limit_type: LimitRestriction::ZETA_PAY_KEY)
    end

    def completed_transfers
      ::Transfer
        .where(
          account: account,
          creator_id: user_ids,
          status: Transfer::FAILED_STATUSES
        )
        .or(
          ::Transfer
            .where(
              creator_id: user_ids,
              account: account,
              status: %w[sent cleared]
            )
            .where.not(transaction_appeared_at: nil)
        )
        .or(
          ::Transfer.where(
            creator_id: user_ids,
            account: account,
            limit_type: LimitRestriction::ZETA_PAY_KEY
          )
        )
    end

    def pending_transfers
      ::Transfer
        .where(
          creator_id: user_ids,
          account: account,
          status: %w[sent],
          transaction_appeared_at: nil
        )
        .where.not(limit_type: LimitRestriction::ZETA_PAY_KEY)
    end
  end
end
