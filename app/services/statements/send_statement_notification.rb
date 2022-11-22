module Statements
  class SendStatementNotification
    attr_reader :account, :statement

    def initialize(account:, statement:)
      @account = account
      @statement = statement
    end

    def process
      notify_owners
    end

    private

    def notify_owners
      return if processed_notifications_at
      account.users.each do |user|
        AccountMailer.monthly_statement(user: user, statement: statement)
          .deliver
      end
      update(processed_notifications_at: Time.now.utc)
    end
  end
end
