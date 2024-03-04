module ZetaPay
  class AccessiblePayees
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def all
      # All users that share a household with the current user
      User
        .joins(:households, :zeta_tags, :accounts)
        .where.not(id: user.id)
        .where(households: user.households)
        .where(zeta_tags: { deleted_at: nil })
        .where(accounts: { status: 'open', zeta_pay_eligible: true })
    end
  end
end
