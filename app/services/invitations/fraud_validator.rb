module Invitations
  class FraudValidator
    DEFAULT_MESSAGE =
      "Sorry, you can't currently join this account. Please contact your Concierge."
    attr_reader :user, :errors

    def initialize(user:)
      @user = user
      @errors = []
      check_fraud
    end

    def check_fraud
      if user.accounts.detect(&:involved_in_fraud?)
        @errors << { invitation: DEFAULT_MESSAGE }
        return
      end

      @errors << { invitation: DEFAULT_MESSAGE } if !user.can_apply_for_account?
    end
  end
end
