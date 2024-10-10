module Activity
  module CardEvents
    class Decline < Activity::Base
      include ApplicationHelper

      EVENT = 'card_declined'

      delegate :card,
               :decline_reason,
               :decline_category,
               :denied?,
               :clean_name,
               :merchant,
               to: :card_event

      def card_event
        @card_event ||= CardEvent.find_by(id: meta['id'])
      end

      def eligible?
        denied? && !card.account.closed? && card_event.external_created_at &&
          card_event.external_created_at > 24.hours.ago
      end

      def process
        return unless card_event.present?

        return false unless eligible?

        if ENV['SERVER_ENV'] != 'preprod' && (meta['skip_cache'] != true) && cache&.value.present?
          # only receive 1 push for each decline reason type once a day.
          return false
        end

        alert =
          Alert.create(
            user:,
            title:,
            subtitle: body,
            source: card,
            event: EVENT,
            meta:
              meta.merge(
                grouping:,
                reason: decline_reason&.downcase || '',
                card_id: card_event.card_id,
                last_four: card.last_four
              ),
            team:
          )

        if user.push_tokens.present?
          PushNotifications::Creator.new(
            user:,
            title:,
            body:,
            event: EVENT,
            no_rollup: true,
            deliver_now: true,
            meta: {
              grouping:,
              alert_id: alert.id,
              card_id: card_event.card_id,
              last_four: card.last_four,
              team_id: team&.id
            },
            priority: 'high'
          ).create
        end
        cache.set(true) # this supports the limiting guard
      end

      def process_async
        process
      end

      def title
        case decline_category
        when :nsf
          '⚠️ Action Required: Insufficient funds'
        when :card_not_active
          '⚠️ Action Required: Activate Card'
        else
          '⚠️ Card Declined'
        end
      end

      def body
        intro =
          if card.companion?
            "#{card.companion.first_name.possessive} companion card ending in #{card.last_four}"
          else
            "Your debit card ending in #{card.last_four}"
          end
        signoff =
          if card.companion?
            'Double-check the card details and try again.'
          else
            'Double-check your card details and try again.'
          end

        case decline_category
        when :invalid_cvv
          "#{intro} was declined at #{clean_name} because the CVV was incorrect. #{signoff}"
        when :incorrect_pin
          "#{intro} was declined at #{clean_name} because the PIN was incorrect. #{signoff}"
        when :card_expiration_mismatch
          "#{intro} was declined at #{clean_name} because the expiry date was incorrect. #{signoff}"
        when :avs_decline
          "#{intro} was declined at #{clean_name} because the address was incorrect. #{signoff}"
        when :card_suspended
          if card.companion?
            "#{card.companion.first_name.possessive} companion card on #{team_name} ending in #{card.last_four} is suspended and cannot be used at #{clean_name}. Tap here for more information."
          else
            "Your #{team_name} card ending in #{card.last_four} is suspended and cannot be used at #{clean_name}. Tap here for more information."
          end
        when :usage_limit_reached
          if card.companion?
            "The purchase at #{clean_name} will be over the #{cents_to_dollars_string card.utilization_calc.real_limit} daily debit card limit. Tap to manage the companion card."
          else
            "Your purchase at #{clean_name} will put you over your #{cents_to_dollars_string card.utilization_calc.real_limit} daily debit card limit."
          end
        when :blocked_merchant
          if card.companion?
            "#{card.companion.first_name.possessive} companion card authorization at #{clean_name} was declined because the #{merchant&.mcc == MerchantCategoryCode::DEFAULT_GAS_STATION_CODE ? 'account balance is not sufficient for a self service pump authorization. Please prepay for gas inside the store instead.' : 'account balance is too low. Tap here to make a deposit.'}"
          else
            "Your card declined at #{clean_name} because your #{team_name} #{merchant&.mcc == MerchantCategoryCode::DEFAULT_GAS_STATION_CODE ? 'account balance is not sufficient for a self service pump authorization. Please prepay for gas inside the store instead.' : 'balance is too low. Tap here to make a deposit.'}"
          end
        when :card_not_active
          if card.companion?
            "Tap here to activate #{card.companion.first_name.possessive} companion card ending in #{card.last_four} on #{team_name} to use it at #{clean_name}."
          else
            "Tap here to activate your #{team_name} card ending in #{card.last_four} to use it at #{clean_name}."
          end
        when :nsf
          if card.companion?
            "Your #{team_name} balance is too low for your #{clean_name} purchase with #{card.companion.first_name.possessive} companion card ending in #{card.last_four}. Tap here to make a deposit."
          else
            "Your #{team_name} balance is too low for your #{clean_name} purchase with your debit card ending in #{card.last_four}. Tap here to make a deposit."
          end
        else
          if card.companion?
            "The purchase at #{clean_name} was declined because the information was incorrect. Tap here to message your Concierge."
          else
            "Your purchase at #{clean_name} was declined because the information was incorrect. Try again or tap here to message your Concierge."
          end
        end
      end

      def grouping
        case decline_category
        when :nsf
          'move_money'
        when :blocked_merchant, :card_not_active, :card_suspended, :invalid_cvv,
             :incorrect_pin, :avs_decline, :card_expiration_mismatch
          card.physical? ? 'physical_cards' : 'virtual_cards'
        else
          'messages'
        end
      end

      private

      def team_name
        team.individual? ? 'Personal Account' : "Team #{team.name}"
      end

      def daily_cache_key
        "card-decline-#{card.id}-#{Date.today}-#{decline_reason}"
      end

      def cache
        Caching::SimpleValue.new(daily_cache_key, expire_in: 24.hours)
      end

      def team
        @team ||= card&.account&.team
      end
    end
  end
end
