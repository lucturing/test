module Cards
  class IssuanceRecorder
    attr_reader :user,
                :companion,
                :account,
                :errors,
                :skip_notifications,
                :card_issue_record,
                :card_product,
                :skip_auto_enqueue,
                :override_active_check,
                :replaces_card_id,
                :fee_code,
                :fee_override_reason,
                :template

    def initialize(
      user:,
      account:,
      companion: nil,
      card_product:,
      skip_notifications: false,
      skip_auto_enqueue: false,
      override_active_check: false,
      replaces_card_id: nil,
      fee_code: nil,
      fee_override_reason: nil,
      template: Card.templates[:standard]
    )
      @user = user
      @account = account
      @companion = companion
      @card_product = card_product
      @skip_notifications = skip_notifications
      @skip_auto_enqueue = skip_auto_enqueue
      @override_active_check = override_active_check
      @replaces_card_id = replaces_card_id
      @fee_code = fee_code
      @fee_override_reason = fee_override_reason
      @template = template
      @errors = []
    end

    def validator
      @validator ||=
        Cards::IssuanceChecker.new(
          account: account,
          user: user,
          companion: companion,
          card_product: card_product
        )
    end

    def issuance_idempotency_key(count:)
      unless owner_id.present?
        raise MissingRequiredFieldError.new(
                'person_id must be a non-empty string'
              )
      end
      @idempotency_key ||=
        "card-issuance-#{card_product.id}-#{account.id}-#{owner_id}-#{count}"
    end

    def issue_first_card
      return true if user.fake_partner?
      if !card_product || card_product.modality != 'virtual'
        if user.cards.exists?(
             account: account,
             card_product: card_product,
             companion: companion
           ) ||
             CardIssueRecord.exists?(
               account: account,
               user: user,
               companion: companion,
               card_product: card_product
             )
          return false
        end
      end

      if owner_id.nil? && !companion.present?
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
      unless owner_id
        @errors << { user: 'Does not have a valid owner ID to issue a card to' }
        sre_escalate
        return false
      end

      if card_product.physical?
        unless override_active_check
          unless validator.allowed?
            @errors << validator.errors.first
            return false
          end
        end

        if validator.should_throttle?
          @errors << {
            user:
              "You've requested too many cards too quickly. Please try again later."
          }
          return false
        end
      end

      create_card_issue_record(
        count:
          CardIssueRecord.where(
            account: account,
            user: user,
            companion: companion,
            card_product: card_product
          ).count + 1
      )
    end

    private

    def owner_id
      @owner_id ||=
        if companion.present?
          companion.external_id
        else
          user.owner_id_for_account(account)
        end
    end

    def create_card_issue_record(count: 0)
      @card_issue_record =
        CardIssueRecord.create(
          account: account,
          user: user,
          companion: companion,
          skip_notifications: skip_notifications,
          idempotency_key: issuance_idempotency_key(count: count),
          card_product: card_product,
          replaces_card_id: replaces_card_id,
          fee_code: fee_code,
          fee_override_reason: fee_override_reason,
          template: template
        )
      @card_issue_record.enqueue_issuing unless skip_auto_enqueue
      @card_issue_record
    end

    def sre_escalate
      ErrorLog.create(
        location: "#{self.class}#process",
        source: user,
        message: 'Card Issuing Failed - missing owner_id',
        data: {
          account_id: account.id,
          user_id: user.id,
          card_product_id: card_product.id,
          companion_id: companion&.id
        },
        escalation: ErrorLog::SRE_ESCALATION
      )
    end
  end
end
