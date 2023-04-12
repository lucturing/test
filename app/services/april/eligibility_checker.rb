module April
  class EligibilityChecker
    attr_reader :user

    SUPPORTED_STATES = %w[AK FL NV SD TN TX WY NY CA WA]

    def initialize(user:)
      @user = user
    end

    def invalid_state?
      return true unless user.profile&.state
      !user.profile.state.upcase.in?(SUPPORTED_STATES)
    end

    def special_allow?
      user&.team_member?
    end

    # disabled april on 4/12/2023
    def status
      if user.current_tax_filing
        return 'eligible'
      else
        return 'invalid_state'
      end

      # return 'eligible' if special_allow?

      # if invalid_state?
      #   'invalid_state'
      # elsif user.current_tax_filing&.locked?
      #   'partner_locked'
      # else
      #   'eligible'
      # end
    end
  end
end
