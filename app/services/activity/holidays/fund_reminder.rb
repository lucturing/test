module Activity
  module Holidays
    class FundReminder < Activity::Base
      include ApplicationHelper
      EVENT = 'holiday_fund_reminder'
      COPY = {
        dec_22: {
          title: '‘Tis the Season 🎄',
          body:
            "Get your Zeta cards for the holidays - simply make your first deposit (cash, not coal) and we'll send 'em your way"
        },
        dec_24: {
          title: 'Ho Ho Hold onto that cash 🎅🏾',
          body:
            'Get jolly and make your first deposit to Zeta, so you and #partner# can spend and save smarter together in 2022'
        },
        dec_28: {
          title: 'Close out 2021 strong 💪',
          body:
            'Fund your Zeta account and get those finances with #partner# on track'
        },
        dec_31: {
          title: '🎊 Don’t wait until the ball drops..',
          body:
            'Add funds to your Zeta account and get going on Team #team_name# top goal for 2022'
        },
        jan_4: {
          title: 'Get on the right track 🏃',
          body:
            'Fund your Zeta account to get your spending & savings automated in ‘22'
        },
        jan_10: {
          title: 'Start making #moneymoves 🕺',
          body:
            'Fund your Zeta account and get those #NewYearNewYou finances with #partner# on track'
        }
      }
      VALID_DATES = COPY.keys

      def process
        return false if team_name.blank?
        return false unless date_slug.in?(VALID_DATES)

        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          meta: meta,
          no_rollup: true,
          priority: 'high'
        ).create
      end

      def title
        COPY[date_slug][:title]
      end

      def body
        COPY[date_slug][:body]
          .gsub('#partner#', user.partner.first_name)
          .gsub('#team_name#', team_name.possessive)
      end

      def team_name
        Account.find(metadata.fetch(:account_id, nil)).team&.name
      end

      def date_slug
        @date_slug ||= metadata.fetch(:date_slug, nil).to_sym
      end

      def metadata
        @metadata ||= meta&.with_indifferent_access || {}
      end

      def process_async
        process
      end
    end
  end
end
