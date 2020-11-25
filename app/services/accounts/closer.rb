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
