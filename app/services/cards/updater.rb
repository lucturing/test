module Cards
  class Updater
    attr_reader :card, :user, :errors, :admin, :response, :override_fees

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
        .map { |id| Cards::UpdateJob.perform_later(id:) }
    end

    def self.enqueue_eligible_for_limit_update
      Card
        .where(updated_initial_limit_at: nil)
        .where('update_initial_limit_at <= ?', Time.current)
        .pluck(:id)
        .map { |id| Cards::LimitUpdaterJob.perform_later(id:) }
    end

    def initialize(card:, user: nil, override_fees: false, admin: nil)
      @card = card
      @user = user || card.user
      @override_fees = override_fees
      @admin = admin
      @errors = []

      return if card.editable_by_user?(@user)

      raise Exception,
            "User ##{user.id} cannot interact with Card ##{card.id}"
    end

    def process
      response = card.vault_client.card_api.get(id: card.tp_id)
      return unless response&.data&.id

      newly_terminated =
        !card.terminated? && response.data.status == Card::TERMINATED
      card.status = response.data.status if response.data.status
      card.expiration = response.data.expiration if response.data.expiration

      if newly_terminated
        # If the card was terminated outside of the system, we
        # still need to deregister the counterparty in Astra
        Cards::Terminator.new(
          card:,
          reason: nil,
          skip_notifications: true
        ).deregister_counterparty
      end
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

      set_cards_plus_field unless card.cards_plus? # set once
      card.save
    end

    def valid_status_transition?(new_status)
      (card.status == Card::ACTIVE && new_status == Card::SUSPENDED) ||
        (card.status == Card::SUSPENDED && new_status == Card::ACTIVE) ||
        (card.status == Card::UNACTIVATED && new_status == Card::ACTIVE)
    end

    def update_status(
      new_status:,
      skip_notification: false,
      bypass_freeze: false
    )
      if card.admin_frozen? && !bypass_freeze && admin.blank?
        errors << { card: 'This card cannot be edited at this time.' }
        return false
      end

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
            response:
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
        if card.suspended?
          # TP automatically suspends DWTs when a card is suspended, so we
          # need to run a sync job to get the updated status
          Cards::SyncDigitalWalletTokensJob.perform_later(card_id: card.id)
        end

        if card.active?
          # TP does NOT automatically re-activate DWTs when a card is
          # unsuspended, so we need to manually re-activate them
          card.digital_wallet_tokens.reload.suspended.each do |dwt|
            DigitalWallet::StatusUpdater.new(
              digital_wallet_token: dwt,
              new_status: DigitalWalletToken::ACTIVE
            ).process
          end
        end
        if activity_event_name && !skip_notification
          ActivityEvent.create(
            user:,
            event: activity_event_name,
            meta: {
              id: card.id
            }
          )
        end
      else
        ErrorLog.create(
          data: {
            response:
          },
          source: card,
          location: self.class,
          message: 'Card status could not be changed'
        )
        process # to force a status update
        errors << {
          status: 'Status could not be changed. Please try again later.'
        }
        false
      end
    end

    def set_pin(pin:)
      if card.admin_frozen? && admin.blank?
        errors << { card: 'This card cannot be edited at this time.' }
        return false
      end
      unless pin && pin.to_s.length == 4
        errors << { pin: 'Your pin must be 4 digits.' }
        return false
      end

      response =
        card.vault_client.card_api.update(id: card.tp_id, params: { pin: })

      if response&.data&.id
        return card.update(pin_is_set: response.data.pin_is_set)
      end

      errors << { pin: 'Pin could not be set. Please try again later.' }
      false
    end

    private

    def terminate_other_physical_cards
      other_activated_physical_cards_for_account.map do |other_card|
        # Use the reason the user recorded when ordering a replacement, or default to "other"
        terminator =
          Terminator.new(
            card: other_card,
            reason:
              if other_card.termination_reason == Card::DAMAGED
                Card::REPLACED
              else
                other_card.termination_reason || Card::OTHER
              end
          )

        terminator.process
        next if other_card.reload.terminated?

        errors << {
          status:
            'Existing card could not be terminated. Please try again later.'
        }
      end
    end

    def other_activated_physical_cards_for_account
      @other_activated_physical_cards_for_account ||=
        card
        .user
        .cards
        .physical
        .activated
        .where(account: card.account, companion: card.companion)
        .where.not(id: card.id)
    end

    def set_cards_plus_field
      # It isn't easy to measure Cards+ engagement because we can't determine which virtual cards should be classified as Cards+. This ticket is to add a field to the virtual card that flags it as a "Cards+ card." That way, we can easily track engagement and make adjustments where needed.
      # What makes a card a Cards+ card?
      # * Non-standard template
      # * When the card was issued, was it the 2nd active VC on the account for that user?
      # * Have the limits been adjusted on the card?
      # * Does it have a category rule set for the card?
      # When these events happen, tag the virtual card as a Cards+ card. We won't backfill virtual card data.
    end
  end
end
