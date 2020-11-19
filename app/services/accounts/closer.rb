module Accounts
  class Closer
    attr_reader :account, :admin

    def initialize(account:, admin:)
      @account = account
      @admin = admin
      @closure_date = closure_date
    end

    def mark_pending_closure(possible_close_date: nil, closure_reason:)
      account.update(
        close_requester: admin,
        close_requested_at: Time.now.utc,
        possible_close_date: possible_close_date,
        closure_reason: closure_reason
      )
    end

    def mark_closed(by:)
      account.update(closed_at: Time.now.utc, closer: by)
    end

    def reverse_closure(by:)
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
