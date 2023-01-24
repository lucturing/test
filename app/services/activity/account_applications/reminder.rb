module Activity
  module AccountApplications
    class Reminder < Activity::Base
      EVENT = 'account_application_reminder'

      def push_part
        meta['push_part']
      end

      def title
        if push_part == 'pt_1'
          '🚨 Action Required: Account Status Pending'
        elsif push_part == 'pt_2'
          '🔒 Unlock a happier financial life in just 2 minutes'
        elsif push_part == 'pt_3'
          "You're soooo close... 🤏 "
        elsif push_part == 'pt_4'
          "Don't forget about your Zeta application!"
        end
      end

      def body
        if push_part == 'pt_1'
          "You're just steps away from your shiny new Zeta joint account - built specifically for families."
        elsif push_part == 'pt_2'
          'Submit your Zeta app and take the stress out of managing your shared finances.'
        elsif push_part == 'pt_3'
          'Complete your Zeta app in less than 5 minutes.'
        elsif push_part == 'pt_4'
          "You and #{user.onboarding_partner&.first_name || 'your partner'} are just steps away from managing your money as a team with Zeta."
        end
      end

      def process
        return unless user&.push_tokens.present? && title && body

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          no_rollup: true,
          meta: {
            grouping: 'overview'
          },
          priority: 'high'
        ).create
      end

      def process_async
        Activity::AsyncProcessJob
          .set(wait_until: delivery_time)
          .perform_later(activity_event_id: id)
      end

      def delivery_time
        DateTime.parse(
          "#{Date.current} 09:00:00 #{user.formatted_timezone || 'Pacific Time (US & Canada)'}"
        )
      end
    end
  end
end
