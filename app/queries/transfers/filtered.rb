module Transfers
  class Filtered
    attr_reader :user, :filter, :account

    def initialize(user:, filter:, account: nil)
      @user = user
      @filter = filter
      @account = account || user.accounts
    end

    def transfers
      return Transfer.none unless user

      if filter == 'current_and_future'
        current_and_future
      elsif filter == 'history'
        completed_transfers
      elsif filter == 'pending'
        pending_transfers
      else
        Transfer.none
      end
    end

    def user_ids
      @user_ids ||= [user.id, user.partner&.id].compact
    end

    def unprocessed_future_xfers
      Transfer.where(
        account: account,
        creator_id: user_ids,
        status: %w[hold pending processing]
      )
    end

    def incomplete_xfers
      Transfer
        .where(account: account, creator_id: user_ids, status: 'sent')
        .where.not(provider: Transfer::CHECK_ISSUE_KEY)
        .where(transaction_appeared_at: nil)
    end

    def bank_hold_xfers
      Transfer
        .where(
          account: account,
          creator_id: user_ids,
          status: 'sent',
          transaction_appeared_at: nil
        )
        .where.not(provider: Transfer::CHECK_ISSUE_KEY)
        .where('completion_estimate >= ?', Time.now.utc)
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
            .where(creator_id: user_ids, account: account, status: 'sent')
            .where('completion_estimate <= ?', Time.now.utc)
            .where.not(transaction_appeared_at: nil)
        )
        .or(
          ::Transfer
            .where(
              creator_id: user_ids,
              account: account,
              status: %w[cleared],
              provider: Transfer::CHECK_ISSUE_KEY
            )
            .where.not(transaction_appeared_at: nil)
        )
    end

    def current_and_future
      unprocessed_future_xfers.or(incomplete_xfers).or(bank_hold_xfers)
    end

    def pending_transfers
      ::Transfer.where(
        creator_id: user_ids,
        account: account,
        status: %w[sent],
        provider: Transfer::CHECK_ISSUE_KEY
      )
    end
  end
end
