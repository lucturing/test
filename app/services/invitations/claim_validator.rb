module Invitations
  class ClaimValidator
    attr_reader :invitation, :errors, :user

    delegate :account, :existing_user, to: :invitation

    def initialize(invitation:, user: nil)
      @invitation = invitation
      @user = user
      @errors = []
      check_errors
    end

    def check_errors
      return if invitation.new_joint?

      if invitation.claimed? && invitation.claimer_id &&
         invitation.claimer_id != user&.id
        @errors << {
          invitation: 'Sorry, this invitation has already been claimed.'
        }
      end

      if invitation.expired?
        @errors << { invitation: 'Sorry, this invitation has expired.' }
      end

      if account
        AccountValidator
          .new(account:, user: existing_user)
          .errors
          .each { |error| @errors << error }

        MemberValidator
          .new(
            account:,
            identity_id: existing_user&.identity_id
          )
          .errors
          .each { |error| @errors << error }
      end

      return unless existing_user

      FraudValidator
        .new(user: existing_user)
        .errors
        .each { |error| @errors << error }
    end
  end
end
