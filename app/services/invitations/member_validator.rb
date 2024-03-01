module Invitations
  class MemberValidator
    DEFAULT_MESSAGE =
      "Sorry, you can't currently join this account. Please contact your Concierge."
    attr_reader :account, :errors

    def initialize(account:)
      @account = account
      @errors = []
      validate
    end

    def subscription
      account.household.subscriptions.active.first
    end

    def household_member_count
      account.household.members.count
    end

    def account_owner_count
      account.owners.count
    end

    def validate
      # above 3 members requires a subscription
      if !subscription || !subscription.has_paid?
        if household_member_count >= Household::DEFAULT_MAX_MEMBERS
          @errors << { household_not_subscribed: DEFAULT_MESSAGE }
          return
        end
      else
        # has been paid
        if household_member_count >= account.household.max_member_count
          @errors << { household_max_members: DEFAULT_MESSAGE }
          return
        end
        if account_owner_count >= Account::MAX_PARTICIPANTS
          @errors << { account_max_owners: DEFAULT_MESSAGE }
          return
        end
      end
    end
  end
end
