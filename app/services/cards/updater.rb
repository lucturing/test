module Cards
  class Updater
    attr_reader :card, :user, :errors, :response

    def self.enqueue
      Card
        .joins(:account)
        .where(account: { status: 'open' })
        .where(fulfillment_status: %w[issued ordered reordered])
        .where.not(status: %w[terminated active])
        .where(
          created_at: 3.months.ago.beginning_of_day..Time.current.end_of_day
        )
        .pluck(:id)
        .map { |id| Cards::UpdateJob.perform_later(id: id) }
    end

    def self.enqueue_eligible_for_limit_update
      Card
        .where(updated_initial_limit_at: nil)
        .where('update_initial_limit_at <= ?', Time.current)
        .pluck(:id)
        .map { |id| Cards::LimitUpdaterJob.perform_later(id: id) }
    end

    def initialize(card:, user: nil)
      @card = card
      @user = user || card.user
      @errors = []

      unless card.user_id == @user.id
        raise Exception.new(
                "User ##{user.id} cannot interact with Card ##{card.id}"
              )
      end
    end

    def process
      response = card.vault_client.card_api.get(id: card.tp_id)
      if response&.data&.id
        card.status = response.data.status if response.data.status
        card.expiration = response.data.expiration if response.data.expiration

        if (response.data.fulfillment || {})['status']
          initial_fulfillment_status = card.fulfillment_status
          if response.data.fulfillment['status']
            card.fulfillment_status = response.data.fulfillment['status']

            if initial_fulfillment_status != 'shipped' &&
                 card.fulfillment_status == 'shipped'
              card.shipped_on = Date.current
            end
          end
        end

        card.save
      end
    end

    def valid_status_transition?(new_status)
      (card.status == Card::ACTIVE && new_status == Card::SUSPENDED) ||
        (card.status == Card::SUSPENDED && new_status == Card::ACTIVE) ||
        (card.status == Card::UNACTIVATED && new_status == Card::ACTIVE)
    end

    def update_status(new_status:, skip_notification: false)
      unless valid_status_transition?(new_status)
        errors << {
          status: "Cannot be changed from #{card.status} to #{new_status}"
        }
      end

      return false if errors.present?

      activating = card.unactivated? && new_status == Card::ACTIVE

      activity_event_name =
        if activating
          'card_activated'
        elsif new_status == Card::SUSPENDED
          'card_frozen'
        elsif card.status == Card::SUSPENDED && new_status == Card::ACTIVE
          'card_unfrozen'
        end

      if activating && card.physical? &&
           other_activated_physical_cards_for_account.exists?
        terminate_other_physical_cards
      end

      if errors.present?
        ErrorLog.create(
          data: {
            response: response
          },
          source: card,
          location: self.class,
          message:
            'Could not terminate existing card before activating replacement'
        )

        return false
      end

      response =
        card.vault_client.card_api.update(
          id: card.tp_id,
          params: {
            status: new_status
          }
        )

      if response&.data&.id
        card.update(status: response.data.status)
        card.update(activated_at: Time.now.utc) unless card.activated_at?
        if activity_event_name && !skip_notification
          ActivityEvent.create(
            user: user,
            event: activity_event_name,
            meta: {
              id: card.id
            }
          )
        end
      else
        ErrorLog.create(
          data: {
            response: response
          },
          source: card,
          location: self.class,
          message: 'Card status could not be changed'
        )
        process # to force a status update
        errors << {
          status: 'Status could not be changed. Please try again later.'
        }
        return false
      end
    end

    def set_pin(pin:)
      unless pin && pin.to_s.length == 4
        errors << { pin: 'Your pin must be 4 digits.' }
        return false
      end

      response =
        card.vault_client.card_api.update(id: card.tp_id, params: { pin: pin })

      if response&.data&.id
        return card.update(pin_is_set: response.data.pin_is_set)
      else
        errors << { pin: 'Pin could not be set. Please try again later.' }
        return false
      end
    end

    def terminate(reason:, issue_new_card: false)
      case reason
      when Card::DAMAGED
        issue_replacement_card(
          reason,
          override_active_check: true,
          process_immediately: true
        )

        return false if errors.present?

        card.update(
          termination_reason: reason,
          replacement_requested_at: Time.current
        )
      when Card::LOST, Card::STOLEN, Card::OTHER, Card::REPLACED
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
            message: 'Card could not be canceled.'
          )
          process # to force a status update
          errors << {
            status: 'Card could not be canceled. Please try again later.'
          }
          return false
        end

        issue_replacement_card(reason) if issue_new_card

        unless reason == Card::OTHER
          ActivityEvent.create(
            user: user,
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
      else
        errors << { reason: 'Must be a valid termination reason.' }
        return false
      end
    end

    private

    def terminate_other_physical_cards
      other_activated_physical_cards_for_account.map do |other_card|
        terminator = self.class.new(card: other_card, user: nil)

        # Use the reason the user recorded when ordering a replacement, or default to "other"
        terminator.terminate(
          reason:
            if other_card.termination_reason == Card::DAMAGED
              Card::REPLACED
            else
              other_card.termination_reason || Card::OTHER
            end
        )
        unless other_card.reload.terminated?
          errors << {
            status:
              'Existing card could not be terminated. Please try again later.'
          }
        end
      end
    end

    def issue_replacement_card(
      reason,
      override_active_check: false,
      process_immediately: false
    )
      card_product =
        if card.physical?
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
      recorder =
        Cards::IssuanceRecorder.new(
          user: user,
          account: card.account,
          card_product: card_product,
          override_active_check: override_active_check,
          skip_auto_enqueue: process_immediately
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

      if process_immediately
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

    def other_activated_physical_cards_for_account
      card
        .user
        .cards
        .physical
        .activated
        .where(account: card.account)
        .where.not(id: card.id)
    end
  end
end
