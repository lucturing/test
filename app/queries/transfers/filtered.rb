module Transfers
  class Filtered
    attr_reader :user, :filter

    def initialize(user:, filter:)
      @user = user
      @filter = filter
    end

    def transfers
      return Transfer.none unless user

      if filter == 'current_and_future'
        current_and_future
      elsif filter == 'history'
        completed_transfers
      else
        Transfer.none
      end
    end

    def user_ids
      @user_ids ||= [user.id, user.partner&.id].compact
    end

    def unprocessed_future_xfers
      Transfer.where(creator_id: user_ids, status: %w[hold pending processing])
    end

    def incomplete_xfers
      Transfer.where(creator_id: user_ids, status: 'sent').where(
        transaction_appeared_at: nil
      )
    end

    def bank_hold_xfers
      Transfer.where(creator_id: user_ids, status: 'sent').where(
        'completion_estimate >= ?',
        Time.now.utc
      ).where.not(transaction_appeared_at: nil)
    end

    def completed_transfers
      ::Transfer.where(
        creator_id: user_ids, status: %w[errored canceled returned]
      ).or(
        ::Transfer.where(creator_id: user_ids, status: 'sent').where(
          'completion_estimate <= ?',
          Time.now.utc
        ).where.not(transaction_appeared_at: nil)
      )
    end

    def current_and_future
      unprocessed_future_xfers.or(incomplete_xfers).or(bank_hold_xfers)
    end
  end
end
