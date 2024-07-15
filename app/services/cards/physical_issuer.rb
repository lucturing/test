module Cards
  class PhysicalIssuer
    attr_reader :account, :user, :companion, :cir, :card, :issuer, :errors

    def initialize(account:, user:, companion: nil)
      @account = account
      @user = user
      @companion = companion
      @errors = []
    end

    def process
      unless validator.allowed?
        @errors = validator.errors
        return false
      end

      if companion.present?
        updater =
          Companions::HostUserUpdater.new(companion: companion, user: user)
        updater.process(async: false)
        if updater.errors.present?
          @errors << {
            companion:
              'There was an issue updating the companion. Please contact your concierge.'
          }
          ErrorLog.create(
            location: "#{self.class}#process",
            source: user,
            message: 'Companion address could not be updated',
            data: {
              account_id: account.id,
              user_id: user.id,
              companion_id: companion.id,
              errors: updater.errors
            },
            escalation: ErrorLog::SRE_ESCALATION
          )
          return false
        end
      end

      @cir = recorder.issue_new_card
      unless cir
        @errors << {
          account:
            'Your physical card could not be issued. Please contact your concierge'
        }
        ErrorLog.create(
          location: "#{self.class}#process",
          source: user,
          message: 'Physical card issuing failed',
          data: {
            account_id: account.id,
            user_id: user.id,
            card_product_id: card_product.id,
            companion_id: companion&.id,
            errors: recorder.errors
          },
          escalation: ErrorLog::SRE_ESCALATION
        )
        return false
      end

      if fee_code_deriver.fee_code.present? &&
           fee_code_deriver.requires_charging?
        unless fee_code_deriver.meets_required_balance?
          @errors << {
            account:
              'There are not enough funds to replace your card. Please add funds to your account and try again.'
          }
          return false
        end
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
            card_product_id: card_product.id,
            companion_id: companion&.id,
            errors: issuer.errors
          }
        )
        Cards::IssueCardJob.perform_later(id: cir.id)
        @errors += issuer.errors
      end

      @card = cir.reload.card
    end

    def card_product
      @card_product ||=
        if companion.present?
          CardProduct.default_companion_physical(
            bank_client: account.bank_client
          )
        else
          CardProduct.default_physical(
            bank_client: account.bank_client,
            account_type: account.account_type
          )
        end
    end

    def validator
      @validator ||=
        Cards::IssuanceChecker.new(
          user: user,
          companion: companion,
          account: account,
          card_product: card_product
        )
    end

    def recorder
      @record ||=
        Cards::IssuanceRecorder.new(
          user: user,
          companion: companion,
          account: account,
          skip_notifications: true,
          card_product: card_product,
          skip_auto_enqueue: true,
          fee_code: fee_code_deriver.fee_code
        )
    end

    def fee_code_deriver
      @fee_code_deriver ||=
        Cards::FeeCodeDeriver.new(
          account: account,
          user: user,
          companion: companion,
          override_fees: false
        )
    end
  end
end
