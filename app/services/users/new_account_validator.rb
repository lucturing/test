module Users
  class NewAccountValidator
    attr_reader :user, :household

    def initialize(user:, household: nil)
      @user = user
      @household = household
    end

    def is_blocked?
      user.person_applications.valid.denied.any?
    end

    def can_open_individual_account?
      user.accounts.individual.open.empty? && user.account_applications.standard.individual.not_archived.inflight.empty?
    end

    def can_open_joint_account?
      user.accounts.joint.open.empty? && user.account_applications.standard.joint.not_archived.inflight.empty?
    end
  end
end
