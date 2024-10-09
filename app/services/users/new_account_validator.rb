module Users
  class NewAccountValidator
    attr_reader :user, :household, :errors

    def initialize(user:, household: nil)
      @user = user
      @household = household
      @errors = []
    end

    def user_is_blocked?
      user.person_applications.valid.denied.any? || user.kyc_application_denied_at.present?
    end

    def household_at_account_max?
      return false unless household

      if household.accounts_maxed_out?
        @errors << { household: 'Maximum number of accounts reached' }
        true
      else
        false
      end
    end

    def can_open_individual_account?
      return false if household_at_account_max?

      if user.accounts.individual.open.empty?
        true
      else
        @errors << { owner: 'Owner already has an open personal account' }
        false
      end
    end

    def can_open_joint_account?(other_owners: [])
      # no household, no problem - open away
      return true unless household
      return false if household_at_account_max?

      owner_set = (other_owners + [user])

      # if any of these owners already have an open joint account in the household, block
      owners_with_joint_in_household = owner_set.select do |owner|
        owner.accounts.where(id: household.accounts.map(&:id)).joint.open.any?
      end
      if owners_with_joint_in_household.any?
        @errors << { owner: 'Owner already has an open joint account' }
        return false
      end

      # if any new members to this household exceed limits, block.
      net_new_members = owner_set.reject do |u|
        household.includes_member?(user: u)
      end

      unless net_new_members.count > household.remaining_member_slots
        return true
      end

      @errors << { household: 'Maximum number of members reached' }
      false
    end
  end
end
