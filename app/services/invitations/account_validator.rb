module Invitations
  class AccountValidator
    DEFAULT_MESSAGE =
      "Sorry, you can't currently join this account. Please contact your Concierge."
    attr_reader :account, :user, :errors

    def initialize(account:, user: nil)
      @account = account
      @user = user
      @errors = []
      validate
    end

    def validate
      if account.user_ids.include?(user&.id)
        @errors << {
          user_already_joined:
            "Sorry, looks like you've already joined this account."
        }
        return
      end

      if account.locked?
        @errors << {
          account_locked:
            "Sorry, this account currently can't be joined. Please contact your Concierge."
        }
        return
      end

      if account.submitted_for_closure? || account.closed?
        @errors << {
          account_closed:
            "Sorry, this account currently can't be joined. Please contact your Concierge."
        }
        return
      end

      if account.individual?
        @errors << {
          account_ineligible:
            "Sorry, this account currently can't be joined. Please contact your Concierge."
        }
        return
      end
    end
  end
end
