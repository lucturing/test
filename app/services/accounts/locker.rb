module Accounts
  class Locker
    attr_accessor :account

    def initialize(account:)
      @account = account
    end

    def lock
      account.users.map do |user|
        ActivityEvent.create(
          event: Activity::Users::AccountLocked::EVENT,
          user: user,
          meta: { id: account.id }
        )
      end
    end

    def unlock
      account.users.map do |user|
        ActivityEvent.create(
          event: Activity::Users::AccountUnlocked::EVENT,
          user: user,
          meta: { id: account.id }
        )
      end
    end
  end
end
