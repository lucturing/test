module Invitations
  class MemberValidator
    DEFAULT_MESSAGE =
      "Sorry, you can't currently join this account. Please contact your Concierge."
    COMPANION_DEFAULT_MESSAGE =
      "Sorry, you can't currently add this companion. Please contact your Concierge."
    attr_reader :account, :user, :errors, :is_companion

    def initialize(account:, user:, is_companion: false)
      @account = account
      @user = user
      @is_companion = is_companion
      @errors = []
      validate
    end

    def subscription
      account.household.subscriptions.active.first
    end

    def household_member_count
      account.household.members.count +
        account
          .companions
          .active
          .where.not(user: account.household.members)
          .count
    end

    def account_member_count
      account.owners.count + account.companions.active.count
    end

    def new_member?
      return true unless user
      !account.household.member_ids.include?(user.id)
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

      # above 3 members requires a subscription
      if new_member? && (!subscription || !subscription.has_paid?)
        if household_member_count >= Household::DEFAULT_MAX_MEMBERS
          @errors << {
            household_not_subscribed:
              is_companion ? COMPANION_DEFAULT_MESSAGE : DEFAULT_MESSAGE
          }
          return
        end
      else
        # has been paid
        if new_member? &&
             household_member_count >= account.household.max_member_count
          @errors << {
            household_max_members:
              is_companion ? COMPANION_DEFAULT_MESSAGE : DEFAULT_MESSAGE
          }
          return
        end
      end
    end
  end
end
