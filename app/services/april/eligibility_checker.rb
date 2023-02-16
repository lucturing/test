module April
  class EligibilityChecker
    attr_reader :user

    SUPPORTED_STATES =
      ENV['SERVER_ENV'] == 'production' ? %w[] : %w[AK FL NV SD TN TX WY NY CA]

    def initialize(user:)
      @user = user
    end

    def invalid_state?
      return true unless user.profile&.state
      !user.profile.state.upcase.in?(SUPPORTED_STATES)
    end

    def special_allow?
      user&.id == User.kevin.id
    end

    def status
      return 'eligible' if special_allow?

      if invalid_state?
        'invalid_state'
      elsif user.current_tax_filing&.locked?
        'partner_locked'
      else
        'eligible'
      end
    end
  end
end
