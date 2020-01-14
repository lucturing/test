module Accounts
  class FilteredQuery
    attr_reader :user, :accounts

    def initialize(user:)
      @user = user
    end

    def accounts
      Account.where(user_id: [user.id, user.partner&.id].compact)
    end
  end
end