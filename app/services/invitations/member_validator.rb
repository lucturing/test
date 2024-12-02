module Invitations
  class MemberValidator
    DEFAULT_MESSAGE =
      "Sorry, you can't currently join this account. Please contact your Concierge."
    COMPANION_DEFAULT_MESSAGE =
      "Sorry, you can't currently add this companion. Please contact your Concierge."
    attr_reader :account, :identity_id, :errors, :is_companion

    def initialize(account:, identity_id:, is_companion: false)
      @account = account
      @identity_id = identity_id
      @is_companion = is_companion
      @errors = []
      validate
    end

    def subscription
      account.household.subscriptions.active.first
    end

    def account_member_count
      account.owners.count + account.companions.active.count
    end

    def new_household_member?
      return true if identity_id.nil?

      account.household.unique_identity_ids.exclude?(identity_id)
    end

    def validate
      # an account can never have more than the max
      if account_member_count >= account.max_participants
        @errors << {
          account_max_owners:
            is_companion ? COMPANION_DEFAULT_MESSAGE : DEFAULT_MESSAGE
        }
        return
      end

      if new_household_member? && account.household.claimed_members_maxed_out?
        if subscription.present? && subscription.has_paid?
          @errors << {
            account_max_owners:
              is_companion ? COMPANION_DEFAULT_MESSAGE : DEFAULT_MESSAGE
          }
        else
          @errors << {
            household_not_subscribed:
              is_companion ? COMPANION_DEFAULT_MESSAGE : DEFAULT_MESSAGE
          }
        end
      end

      nil
    end
  end
end
