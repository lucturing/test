module Activity
  module CardEvents
    class Decline < Activity::Base
      include ApplicationHelper

      EVENT = 'card_declined'

      delegate :card, :decline_reason, :denied?, :clean_name, to: :card_event

      def card_event
        @card_event ||= CardEvent.find_by(id: meta['id'])
      end

      def eligible?
        denied? && !card.account.closed? && card_event.external_created_at &&
          card_event.external_created_at > 24.hours.ago
      end

      def process
        return unless card_event && user.push_tokens.present?

        return false unless eligible?

        if ENV['SERVER_ENV'] != 'preprod'
          if meta['skip_cache'] != true
            # only receive 1 push for each decline reason type once a day.
            return false if cache&.value.present?
          end
        end

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            source: card,
            event: EVENT,
            meta: meta.merge(grouping: grouping, reason: reason),
            team: card&.account&.team
          )

        PushNotifications::Creator.new(
          user: card.user,
          title: title,
          body: body,
          event: EVENT,
          no_rollup: true,
          deliver_now: true,
          meta: {
            grouping: grouping,
            alert_id: alert.id,
            card_id: card_event.card_id
          },
          priority: 'high'
        ).create

        cache.set(true) #this supports the limiting guard
      end

      def process_async
        process
      end

      def reason
        @reason ||= decline_reason&.downcase || ''
      end

      def title
        if reason == 'nsf'
          '⚠️ Action Required: Insufficient funds'
        elsif reason.include?('not active')
          '⚠️ Action Required: Activate Card'
        else
          '⚠️ Card Declined'
        end
      end

      def body
        if reason.include?('usage limit reached')
          "Your purchase at #{clean_name} will put you over your #{cents_to_dollars_string card.utilization_calc.real_limit} daily debit card limit."
        elsif reason == 'nsf'
          "Your account balance is too low for your #{clean_name} purchase. Tap here to make a deposit."
        elsif reason.include?('not active')
          "Tap here to activate your card, so you can use it at #{clean_name}."
        elsif reason.include?('blocked merchant')
          "Your authorization at #{clean_name} was declined because your balance is too low. Tap here to make a deposit."
        else
          "Your purchase at #{clean_name} was declined because the information was incorrect. Try again or tap here to message your Concierge."
        end
      end

      def grouping
        if reason == 'nsf'
          'move_money'
        elsif reason.include?('not active')
          card.physical? ? 'physical_cards' : 'virtual_cards'
        elsif reason.include?('suspended')
          card.physical? ? 'physical_cards' : 'virtual_cards'
        elsif reason.include?('blocked merchant')
          'overview'
        else
          'messages'
        end
      end

      private

      def daily_cache_key
        "card-decline-#{card.id}-#{Date.today}-#{decline_reason}"
      end

      def cache
        Caching::SimpleValue.new(daily_cache_key, expire_in: 24.hours)
      end
    end
  end
end
