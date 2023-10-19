module Activity
  module Cards
    class Tokenized < Activity::Base
      # Emitted when a card is sucessfully added to a digital wallet
      EVENT = 'card_tokenized'.freeze

      def process
        # TODO: Remove this feature flag once we're ready to go live

        enabled =
          ENV.fetch('DIGITAL_WALLET_NOTIFICATIONS_ENABLED', 'false') == 'true'

        return unless user.team_member? || enabled

        return unless card.present? && digital_wallet_token&.should_notify?

        body = <<~MSG.squish
        Your #{card.modality} #{card.account.joint? ? 'Joint' : 'Personal'} Zeta 
        card ending in #{card.last_four} was successfully added to
        #{digital_wallet_token.humanized_wallet_name}.
        MSG

        Alert.create(
          user: user,
          title: '💳 Your card has been added to a digital wallet',
          subtitle: body,
          event: EVENT,
          meta: meta.merge(card_id: card.id, grouping: 'cards'),
          team: team
        )

        CardMailer.added_to_wallet(
          user: user,
          digital_wallet_token: digital_wallet_token
        ).deliver_later

        digital_wallet_token.update!(card_owner_notified_at: Time.current)
      end

      def process_async
        process
      end

      private

      def card
        digital_wallet_token&.card
      end

      def digital_wallet_token
        @digital_wallet_token ||=
          user.digital_wallet_tokens.find_by(id: meta['id'])
      end

      def team
        card.account&.team
      end
    end
  end
end
