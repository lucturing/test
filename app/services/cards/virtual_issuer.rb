module Cards
  class VirtualIssuer
    attr_reader :account,
                :user,
                :admin,
                :template,
                :cir,
                :card,
                :issuer,
                :errors

    def initialize(
      account:,
      user:,
      admin: nil,
      template: Card.templates[:standard]
    )
      @account = account
      @user = user
      @admin = admin
      @template = template
      @errors = []
    end

    def process
      unless validator.allowed?
        @errors = validator.errors
        return
      end

      @cir = recorder.issue_new_card
      unless cir
        @errors << {
          account:
            'Your virtual card could not be issued. Please contact your concierge'
        }
        ErrorLog.create(
          location: "#{self.class}#process",
          source: user,
          message: 'Virtual card issuing failed',
          data: {
            account_id: account.id,
            user_id: user.id,
            card_product_id: card_product.id
          },
          escalation: ErrorLog::SRE_ESCALATION
        )
        return
      end

      @issuer = Cards::Issuer.new(card_issue_record: cir)
      issuer.process

      unless issuer.cir.processed_at.present?
        ErrorLog.create(
          location: "#{self.class}#process",
          source: cir,
          message: 'Card Issue Record failed to process',
          data: {
            account_id: account.id,
            user_id: user.id,
            card_product_id: card_product.id
          }
        )
        Cards::IssueCardJob.perform_later(id: cir.id)
        @errors += issuer.errors
      end

      @card = cir.reload.card.tap { |c| record_cards_plus_field(c) }
    end

    def card_product
      @card_product ||=
        CardProduct.default_rotating_virtual_for_account(
          account:,
          user:
        )
    end

    def validator
      @validator ||=
        Cards::IssuanceChecker.new(
          user:,
          account:,
          card_product:,
          skip_subscriber_check: admin.present?,
          template:
        )
    end

    def recorder
      @record ||=
        Cards::IssuanceRecorder.new(
          user:,
          account:,
          skip_notifications: true,
          card_product:,
          skip_auto_enqueue: true,
          template:
        )
    end

    def record_cards_plus_field(card)
      return unless card&.persisted? && card&.virtual?

      # Non-standard cards are always Cards+
      if card.template != Card.templates[:standard]
        card.update(cards_plus: true)
        return
      end
      # if this user has a virtual card already active on this account,
      # assume this card is related to Cards+
      if account
         .cards
         .where(user:)
         .virtual
         .not_canceled
         .where.not(id: card.id)
         .exists? && user.has_cards_plus?
        card.update(cards_plus: true)
      end
    end
  end
end
