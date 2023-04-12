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

    def status
      return 'eligible' if user&.team_member?
      unless user.profile&.state &&
               user.profile.state.upcase.in?(supported_states)
        return 'invalid_state'
      end

      return 'partner_locked' if user.current_tax_filing&.locked?

      if user.current_tax_filing.present? && !user.current_tax_filing.locked?
        'eligible'
      else
        'invalid_state'
      end
    end
  end
end
