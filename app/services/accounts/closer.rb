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
        .where(account: account)
        .map do |rt|
          RecurringTransfers::Destroyer.new(
            recurring_transfer: rt,
            user: rt.creator
          ).process
        end
      Transfer
        .unprocessed
        .where(account: account)
        .map { |xfer| xfer.cancel!(by_user: true) }
      Bill
        .where(account: account)
        .not_deleted
        .map do |bill|
          Bills::Destroyer.new(bill: bill, user: bill.creator).process
        end
      BillPayment
        .where('send_date >= ?', Date.current)
        .where(account: account)
        .map { |bp| bp.mark_canceled(canceler: bp.creator) }

      account.update(closed_at: Time.current, closer: by)
      unless account.team&.archived_at
        account.team&.update(archived_at: Time.current, archiver: by)
      end
      initial_user = account.users.order(:created_at).first
      if initial_user
        Analytics::Branch.track_custom(
          global_id: initial_user.global_id,
          event: 'Closed_Account',
          ip:
            initial_user
              .analytics_events
              .where.not(ip_address: nil)
              .last
              &.ip_address
        )
      end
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
