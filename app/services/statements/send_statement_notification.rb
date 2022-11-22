module Statements
  class SendStatementNotification
    attr_reader :account, :statement

    def initialize(account:, statement:)
      @account = account
      @statement = statement
    end

    def process
      notify_account_owners_once
    end

    private

    def ikey_slug
      "#{self.class.name}.#{statement.date.strftime('%Y-%m-%d')}.#{account.id}"
    end

    def notify_account_owners_once
      return if statement.processed_notifications_at?

      ikey =
        begin
          IdempotencyKey.create(key: ikey_slug, location: self.class.name)
        rescue ActiveRecord::RecordNotUnique
          nil
        end

      if ikey&.persisted?
        account.users.each do |user|
          AccountMailer.monthly_statement(user: user, statement: statement)
            .deliver
        end
        update(processed_notifications_at: Time.now.utc)
      end
    end
  end
end
