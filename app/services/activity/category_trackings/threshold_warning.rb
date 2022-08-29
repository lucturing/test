module Activity
  module CategoryTrackings
    class ThresholdWarning < Activity::Base
      include ApplicationHelper

      #deprecated

      EVENT = 'category_tracking_warning'

      def tracking
        @tracking ||= CategoryTracking.find_by(id: meta['id'])
      end

      def account
        @account ||= user.accounts.find_by(id: meta['account_id'])
      end

      def process
        return false unless tracking
        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            expires_at: 10.days.from_now,
            meta: meta.merge(grouping: 'overview')
          )
        if user.push_new_charges
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: EVENT,
            meta:
              meta
                .except('id')
                .merge(
                  grouping: 'transaction',
                  search: tracking.category.hashtag,
                  alert_id: alert.id,
                  team_id: account&.team&.id
                ),
            no_rollup: true
          ).create
        end
      end

      def process_async
        process
      end

      def title
        "Your #{tracking.category.hashtag} tracker is at #{meta['perc']}%"
      end

      def body
        "You've spent #{
          cents_to_dollars_string meta['amount_in_cents']
        } out of your #{cents_to_dollars_string tracking.amount_in_cents} #{
          tracking.category.hashtag
        } limit. Tap here for more info."
      end
    end
  end
end
