module Accounts
  class Closer
    attr_reader :account, :by

    def initialize(account:, by:)
      @account = account
      @by = by
    end

    def mark_pending_closure(possible_close_date: nil, closure_reason:)
      account.update(
        close_requester: by,
        close_requested_at: Time.now.utc,
        possible_close_date: possible_close_date,
        closure_reason: closure_reason
      )
      if by.is_a?(User)
        account.users.map do |user|
          AccountMailer.close_account(user: user, account: account).deliver
        end
      end
    end

    def mark_closed
      return true if account.closed?
      RecurringTransfer
        .active
        .where(creator_id: account.user_ids)
        .map do |rt|
          RecurringTransfers::Destroyer.new(
            recurring_transfer: rt,
            user: rt.creator
          ).process
        end
      Transfer
        .unprocessed
        .where(creator_id: account.user_ids)
        .map { |xfer| xfer.cancel!(by_user: true) }
      Bill
        .where(account: account)
        .not_deleted
        .map do |bill|
          Bills::Destroyer.new(bill: bill, user: bill.creator).process
        end
      BillPayment
        .where('send_date >= ?', Date.current)
        .where(creator_id: account.user_ids)
        .map { |bp| bp.mark_canceled(canceler: bp.creator) }

      account.update(closed_at: Time.now.utc, closer: by)
    end

    def reverse_closure
      account.update(
        close_requester: nil,
        close_requested_at: nil,
        possible_close_date: nil,
        closure_reason: nil,
        closed_at: nil,
        closer: nil
      )
    end
  end
end
