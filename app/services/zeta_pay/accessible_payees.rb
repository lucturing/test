module ZetaPay
  class AccessiblePayees
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def all
      # All users that share a household with the current user
      User
        .joins(:households)
        .joins(:zeta_tags)
        .where.not(id: user.id)
        .where(households: user.households)
        .where(zeta_tags: { deleted_at: nil })
    end
  end
end
