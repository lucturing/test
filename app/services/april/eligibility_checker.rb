module April
  class EligibilityChecker
    attr_reader :user

    SUPPORTED_STATES = %w[CA]

    def initialize(user:)
      @user = user
    end

    def supported_states
      # old states: %w[AK FL NV SD TN TX WY NY CA WA]
      if Time.current.after?(Date.parse('2023-10-16').beginning_of_day)
        []
      else
        ['CA']
      end
    end

    def invalid_state?
      return true unless user.profile&.state
      !user.profile.state.upcase.in?(supported_states)
    end

    def special_allow?
      user&.team_member?
    end

    def status
      return 'eligible' if special_allow?

      if invalid_state?
        'invalid_state'
      elsif user.current_tax_filing&.locked?
        'partner_locked'
      elsif user.current_tax_filing.present? && !user.current_tax_filing.locked?
        'eligible'
      end
    end
  end
end
