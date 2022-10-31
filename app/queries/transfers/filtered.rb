module Transfers
  class Filtered
    attr_reader :user, :filter, :account_ids

    def initialize(user:, filter:, account:)
      @user = user
      @filter = filter
      @account_ids = [*account].map(&:id)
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
      Transfer.where(
        account_id: account_ids,
        creator_id: user_ids,
        status: %w[hold pending processing]
      )
    end

    def completed_transfers
      ::Transfer
        .where(
          account_id: account_ids,
          creator_id: user_ids,
          status: Transfer::FAILED_STATUSES
        )
        .or(
          ::Transfer
            .where(
              creator_id: user_ids,
              account_id: account_ids,
              status: %w[sent cleared]
            )
            .where.not(transaction_appeared_at: nil)
        )
    end

    def pending_transfers
      ::Transfer.where(
        creator_id: user_ids,
        account_id: account_ids,
        status: %w[sent],
        transaction_appeared_at: nil
      )
    end

    def user_ids
      AccountOwnership.where(account_id: account_ids).pluck(:user_id).uniq
    end
  end
end
