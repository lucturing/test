module Cards
  class IssuanceRecorder
    attr_reader :user, :account

    def initialize(user:, account:)
      @user = user
      @account = account
    end

    def first_issue_idempotency_key(owner_id:)
      unless owner_id.present?
        raise MissingRequiredFieldError.new(
                'person_id must be a non-empty string'
              )
      end
      @idempotency_key ||= Base64.encode64("#{owner_id}-first-issue")
    end

    def get_owner_id
      user.account_ownerships.where(account: account).where.not(
        tp_owner_id: nil
      ).order(:created_at).last&.tp_owner_id
    end

    def issue_first_card
      if user.cards.exists?(account: account) ||
           CardIssueRecord.exists?(account: self, user: user)
        return false
      end

      owner_id = get_owner_id
      if owner_id.nil?
        Users::OwnerSync.new(account: self, user: user).process
        @user = user.reload
      end

      owner_id = get_owner_id

      if owner_id.present?
        CardIssueRecord.create(
          account: account,
          user: user,
          idempotency_key: first_issue_idempotency_key(owner_id: owner_id)
        )
      else
        SlackNotifier.send(
          "Account ##{id} could not issue cards to User ##{
            user.id
          } - tp_person_id is nil",
          eng: ENV['SERVER_ENV'] != 'production'
        )
      end
    end
  end
end
