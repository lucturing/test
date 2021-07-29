module Cards
  class IssuanceRecorder
    REPLACEMENT_THROTTLE_MINUTES = 3

    attr_reader :user,
                :account,
                :errors,
                :skip_notifications,
                :card_issue_record

    def initialize(user:, account:, skip_notifications: false)
      @user = user
      @account = account
      @skip_notifications = skip_notifications
      @errors = []
    end

    def issuance_idempotency_key(owner_id:, count:)
      unless owner_id.present?
        raise MissingRequiredFieldError.new(
                'person_id must be a non-empty string'
              )
      end
      @idempotency_key ||= Base64.encode64("card-issuance-#{owner_id}-#{count}")
    end

    def issue_first_card
      if user.cards.exists?(account: account) ||
           CardIssueRecord.exists?(account: self, user: user)
        return false
      end

      if owner_id.nil?
        Users::OwnerSync.new(account: account, user: user).process
        @user = user.reload
        @owner_id = user.owner_id_for_account(account)
      end

      unless owner_id.present?
        notify_slack_of_owner_issue
        return false
      end

      create_card_issue_record
    end

    def issue_new_card
      if Card
           .where(account_id: account.id, user: user)
           .where.not(status: 'terminated')
           .exists?
        @errors << { user: 'Already has an active card for this account' }
        return false
      end

      if CardIssueRecord.where(
           account_id: account.id,
           user: user,
           created_at: REPLACEMENT_THROTTLE_MINUTES.minutes.ago..Time.current
         ).exists?
        @errors << {
          user:
            "Too many cards issued for this user in the last #{
              REPLACEMENT_THROTTLE_MINUTES
            } minutes."
        }
        return false
      end

      unless owner_id
        @errors << { user: 'Does not have a valid owner ID to issue a card to' }
        notify_slack_of_owner_issue
        return false
      end

      create_card_issue_record(
        count: CardIssueRecord.where(account: account, user: user).count
      )
    end

    private

    def owner_id
      @owner_id ||= user.owner_id_for_account(account)
    end

    def create_card_issue_record(count: 0)
      @card_issue_record =
        CardIssueRecord.create(
          account: account,
          user: user,
          skip_notifications: skip_notifications,
          idempotency_key:
            issuance_idempotency_key(owner_id: owner_id, count: count),
          card_product:
            if account.bank_client == Vault::Client::TP_FBO_KEY
              CardProduct.default_fbo_card_product
            else
              nil
            end
        )
    end

    def notify_slack_of_owner_issue
      SlackNotifier.send(
        "Account ##{account.id} could not issue cards to User ##{
          user.id
        } - tp_person_id is nil",
        eng: ENV['SERVER_ENV'] != 'production'
      )
    end
  end
end
