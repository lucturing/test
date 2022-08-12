module Cards
  class IssuanceRecorder
    REPLACEMENT_THROTTLE_MINUTES = 3

    attr_reader :user,
                :account,
                :errors,
                :skip_notifications,
                :card_issue_record,
                :card_product,
                :skip_auto_enqueue,
                :override_active_check

    def initialize(
      user:,
      account:,
      skip_notifications: false,
      card_product: nil,
      skip_auto_enqueue: false,
      override_active_check: false
    )
      @user = user
      @account = account
      @card_product =
        card_product || if account.bank_client == Vault::Client::TP_FBO_KEY
          CardProduct.physical_fbo_card_product
        else
          nil
        end
      @skip_notifications = skip_notifications
      @skip_auto_enqueue = skip_auto_enqueue
      @override_active_check = override_active_check
      @errors = []
    end

    def issuance_idempotency_key(count:)
      unless owner_id.present?
        raise MissingRequiredFieldError.new(
                'person_id must be a non-empty string'
              )
      end
      @idempotency_key ||=
        if card_product
          # we dont need to base64 these.
          "card-issuance-#{card_product.id}-#{owner_id}-#{count}"
        else
          # keep this as base64 so we dont interrupt miser idempotency
          Base64.encode64("card-issuance-#{owner_id}-#{count}")
        end
    end

    def issue_first_card
      return true if user.fake_partner?
      if !card_product || card_product.modality != 'virtual'
        if user.cards.exists?(account: account, card_product: card_product) ||
             CardIssueRecord.exists?(
               account: account,
               user: user,
               card_product: card_product
             )
          return false
        end
      end

      if owner_id.nil?
        Users::OwnerSync.new(account: account, user: user).process
        @user = user.reload
        @owner_id = user.owner_id_for_account(account)
      end

      unless owner_id.present?
        sre_escalate
        return false
      end

      create_card_issue_record(count: 0)
    end

    def issue_new_card
      return true if user.fake_partner?
      if card_product&.modality != 'virtual'
        unless override_active_check
          active_card =
            Card.where(account: account, user: user, card_product: card_product)
              .not_canceled
          if active_card.exists?
            @errors << { user: 'Already has an active card for this account' }
            return false
          end
        end

        throttle_gate =
          CardIssueRecord.where(
            account_id: account.id,
            user: user,
            created_at: REPLACEMENT_THROTTLE_MINUTES.minutes.ago..Time.current,
            card_product: card_product
          ).exists?

        if throttle_gate
          @errors << {
            user:
              "Too many cards issued for this user in the last #{
                REPLACEMENT_THROTTLE_MINUTES
              } minutes."
          }
          return false
        end
      end

      unless owner_id
        @errors << { user: 'Does not have a valid owner ID to issue a card to' }
        sre_escalate
        return false
      end

      create_card_issue_record(
        count:
          CardIssueRecord.where(
            account: account,
            user: user,
            card_product: card_product
          ).count + 1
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
          idempotency_key: issuance_idempotency_key(count: count),
          card_product: card_product
        )
      @card_issue_record.enqueue_issuing unless skip_auto_enqueue
      @card_issue_record
    end

    def sre_escalate
      Canary::Escalations::Sre.notify(
        'Card Issuing Failed - missing owner_id',
        { user_id: user.id, account_id: account.id }
      )
    end
  end
end
