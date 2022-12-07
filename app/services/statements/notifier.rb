module Statements
  class Notifier
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def process
      notify_user_once
    end

    private

    def ikey_slug
      "#{self.class.name}.#{Date.current.strftime('%Y-%m-%d')}.#{user.id}"
    end

    def notify_user_once
      ikey =
        begin
          IdempotencyKey.create(key: ikey_slug, location: self.class.name)
        rescue ActiveRecord::RecordNotUnique
          nil
        end

      if ikey&.persisted?
        AccountMailer.monthly_statement(user: user, date: Date.current).deliver
      end
    end
  end
end
