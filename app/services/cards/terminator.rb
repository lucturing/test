module Cards
  class Terminator
    attr_reader :card,
                :card_product,
                :errors,
                :fee_code,
                :fee_code_deriver,
                :issue_new_card,
                :override_fees,
                :fee_override_reason,
                :reason,
                :skip_notifications

    def initialize(
      card:,
      reason:,
      issue_new_card: false,
      override_fees: false,
      fee_override_reason: nil,
      skip_notifications: false
    )
      @card = card
      @skip_notifications = skip_notifications
      @reason = reason
      @issue_new_card = issue_new_card
      @override_fees = override_fees
      @fee_override_reason = fee_override_reason
      @fee_code_deriver =
        FeeCodeDeriver.new(
          account: card.account,
          user: card.user,
          override_fees: override_fees,
          companion: card.companion
        )

      @fee_code = card.physical? ? fee_code_deriver.fee_code : nil
      @card_product =
        if card.companion.present?
          CardProduct.default_companion_physical(
            bank_client: card.account.bank_client
          )
        elsif card.physical?
          CardProduct.default_physical(
            bank_client: card.bank_client,
            account_type: card.account.account_type
          )
        elsif card.virtual?
          CardProduct.default_virtual(
            bank_client: card.bank_client,
            account_type: card.account.account_type
          )
        end
      @errors = []
    end

    def run_fee_balance_check
      return unless issue_new_card
      if fee_code.present? && fee_code_deriver.requires_charging?
        unless fee_code_deriver.meets_required_balance?
          errors << {
            status:
              'There are not enough funds to replace your card. Tap to add funds.'
          }
        end
      end
    end

    def process
      if card.admin_frozen?
        errors << { card: 'This card cannot be edited at this time.' }
        return false
      end

      unless reason.in?(Card::TERMINATION_REASONS)
        errors << { reason: 'Must be a valid termination reason.' }
        return false
      end

      # damaged issues a new card but doesnt terminate the old one
      if reason == Card::DAMAGED
        # will be reissuing so need to balance check first.
        run_fee_balance_check
        return false if errors.present?

        issue_replacement_card(override_active_check: true)

        return false if errors.present?

        return(
          card.update(
            termination_reason: reason,
            replacement_requested_at: Time.current
          )
        )
      end

      # on new card issuing, do a balance check if the fee code is chargable
      run_fee_balance_check if issue_new_card
      return false if errors.present?

      terminate_card
      return false if errors.present?

      deregister_counterparty if card.internal_counterparty.present?
      issue_replacement_card if issue_new_card
      unless reason == Card::OTHER
        ActivityEvent.create(
          user: card.user,
          event:
            if reason == Card::REPLACED
              "card_#{Card::DAMAGED}"
            else
              "card_#{reason}"
            end,
          meta: {
            id: card.id
          }
        )
      end
    end

    def terminate_card
      response =
        card.vault_client.card_api.update(
          id: card.tp_id,
          params: {
            status: Card::TERMINATED
          }
        )
      if response&.data&.id
        card.update(
          status: response.data.status,
          termination_reason: reason,
          terminated_at: Time.now.utc
        )
      else
        ErrorLog.create(
          data: {
            response: response
          },
          source: card,
          location: self.class,
          message: "#{card.template.titleize} Card could not be terminated."
        )
        Updater.new(card: card).process # force a status update
        errors << {
          status: 'Card could not be canceled. Please try again later.'
        }
        return false
      end
    end

    def deregister_counterparty
      if card.internal_counterparty&.astra_id.present?
        Astra::Cards::Destroyer.new(counterparty: card.internal_counterparty)
          .process
      end
    end

    def issue_replacement_card(override_active_check: false)
      if card.companion.present?
        updater =
          Companions::HostUserUpdater.new(
            companion: card.companion,
            user: card.user
          )
        updater.process(async: false)
        if updater.errors.present?
          @errors << {
            companion:
              'There was an issue updating the companion. Please contact your concierge.'
          }
          ErrorLog.create(
            location: "#{self.class}#process",
            source: card.user,
            message: 'Companion address could not be updated',
            data: {
              original_card_id: card.id,
              errors: updater.errors
            },
            escalation: ErrorLog::SRE_ESCALATION
          )
          return false
        end
      end

      recorder =
        Cards::IssuanceRecorder.new(
          user: card.user,
          account: card.account,
          card_product: card_product,
          override_active_check: override_active_check,
          skip_auto_enqueue: true,
          replaces_card_id: card.id,
          fee_code: card.physical? ? fee_code : nil,
          fee_override_reason: fee_override_reason,
          companion: card.companion
        )
      cir = recorder.issue_new_card

      if recorder.errors.present?
        @errors = recorder.errors
        return false
      end

      if !cir.persisted?
        message =
          "Card was canceled, but its replacement couldn't be issued. Please contact your Concierge."
        ErrorLog.create(
          location: "#{self.class}#issue_replacement_card",
          source: card,
          message: message,
          data: {
            card_id: card.id,
            reason: reason,
            issue_new_card: true,
            errors: recorder.errors
          }
        )
        errors << { status: message }
        return false
      end

      issuer =
        Cards::Issuer.new(card_issue_record: cir, override_active_check: true)
      issuer.process
      unless issuer.cir.processed_at.present?
        errors << {
          status:
            "Replacement card couldn't be issued. Please contact your Concierge."
        }
        return false
      end
    end
  end
end
