module Invitations
  class ClaimValidator
    attr_reader :invitation, :errors

    delegate :account, :existing_user, to: :invitation

    def initialize(invitation:)
      @invitation = invitation
      @errors = []
      check_errors
    end

    def check_errors
      return if invitation.new_joint?

      if invitation.claimed?
        @errors << {
          invitation: 'Sorry, this invitation has already been claimed.'
        }
      end

      if invitation.expired?
        @errors << { invitation: 'Sorry, this invitation has expired.' }
      end

      if account
        AccountValidator
          .new(account: account, user: existing_user)
          .errors
          .each { |error| @errors << error }

        MemberValidator
          .new(account: account, user: existing_user)
          .errors
          .each { |error| @errors << error }
      end

      if existing_user
        FraudValidator
          .new(user: existing_user)
          .errors
          .each { |error| @errors << error }
      end
    end
  end
end
