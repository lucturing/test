module Activity
  module CardEvents
    class TokenizationFailed < Activity::Base
      # Lets the user know there was an issue and what the issue was when trying to add a card to wallet.

      EVENT = 'card_tokenization_failed'.freeze

      def process
        enabled =
          ENV.fetch('DIGITAL_WALLET_NOTIFICATIONS_ENABLED', 'false') == 'true'

        return unless user.team_member? || enabled
        return unless card.present? && digital_wallet_token&.should_notify?

        body = <<~MSG.squish
          Your #{card.modality} #{card.account.individual? ? 'Personal' : 'Joint'} Zeta card
          ending in #{card.last_four} could not be added to
          #{digital_wallet_token.humanized_wallet_name}
          because #{humanized_decline_reason}.
        MSG

        grouping = card.virtual? ? 'virtual_cards' : 'physical_cards'

        PushNotifications::Creator.new(
          user: user,
          title: '⚠️ Your card could not be added to a digital wallet',
          body: body,
          event: EVENT,
          no_rollup: true,
          meta:
            meta.merge(card_id: card.id, grouping: grouping, team_id: team&.id),
          priority: 'high'
        ).create

        digital_wallet_token.update!(card_owner_notified_at: Time.current)
      end

      def process_async
        process
      end

      private

      def card
        digital_wallet_token&.card
      end

      def card_event
        @card_event ||= digital_wallet_token.card_events.declined.last
      end

      def digital_wallet_token
        @digital_wallet_token ||=
          user.digital_wallet_tokens.find_by(id: meta['id'])
      end

      def humanized_decline_reason
        case card_event&.decline_reason
        when 'Invalid CVV'
          'the CVV was entered incorrectly'
        when 'Card Expiration Mismatch'
          'the expiration date was entered incorrectly'
        when 'Invalid Zip Code'
          'the zip code was entered incorrectly'
        when 'Card Suspended'
          "the card is suspended. You'll need to unsuspend the card to add it to your wallet"
        when 'Card Terminated', 'Network Code: 1919'
          'the card is terminated'
        when 'Card Not Active',
             'Card Not Activated Or Digital Wallet Token Not In Active State'
          "the card is not activated. You'll need to activate the card to add it to your wallet"
        else
          'of an error'
        end
      end

      def team
        card.account&.team
      end
    end
  end
end
