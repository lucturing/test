module Astra
  class Accounts
    attr_reader :user, :account

    def initialize(user:, account:)
      @user = user
      @account = account
    end

    def process
      ensure_authorization
      # create
      # create api client tracking
    end
  end
end
