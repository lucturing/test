module April
  class EligibilityChecker
    attr_reader :user

    SUPPORTED_STATES = %w[AK FL NV TX SD TN WA WY NH]

    # Add this to the array later
    # NY
    # Add this to the array later
    # CA

    def initialize(user:)
      @user = user
    end

    def status
      return 'invalid_state' unless user.profile&.state # needed for NullUser to not blow up
      if !user.profile.state.upcase.in?(SUPPORTED_STATES)
        'invalid_state'
      elsif user.current_tax_filing&.locked?
        'partner_locked'
      else
        'eligible'
      end
    end
  end
end
