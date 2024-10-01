module Activity
  module Cards
    class Tokenized < Activity::Base
      # Emitted when a card is sucessfully added to a digital wallet
      EVENT = 'card_tokenized'.freeze

      def process
        return unless card.present? && digital_wallet_token&.should_notify?
        unless digital_wallet_token&.external_created_at&.after?(1.month.ago)
          return
        end

        if card.companion?
          CompanionMailer.card_added_to_wallet(
            user:,
            card:,
            digital_wallet_token:
          ).deliver_later
        else
          body = <<~MSG.squish
            Your #{card.modality} #{card.account.joint? ? 'Joint' : 'Personal'} Zeta
            card ending in #{card.last_four} was successfully added to
            #{digital_wallet_token.humanized_wallet_name}.
          MSG

          Alert.create(
            user:,
            title: '💳 Your card has been added to a digital wallet',
            subtitle: body,
            event: EVENT,
            meta: meta.merge(card_id: card.id, grouping: 'cards'),
            team:
          )

          CardMailer.added_to_wallet(
            user:,
            digital_wallet_token:
          ).deliver_later
        end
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
