module Activity
  module Holidays
    class FundReminder < Activity::Base
      include ApplicationHelper

      EVENT = 'holiday_fund_reminder'
      VALID_DATES = %i[dec_20 dec_24 dec_28 dec_30 jan_4 jan_10]

      COPY = {
        dec_20: {
          title: '‘Tis the Season 🎄',
          body:
            "Get your Zeta cards for the holidays - simply make your first deposit (cash, not coal) and we'll send 'em your way"
        },
        dec_24: {
          title: 'Ho Ho Hold onto that cash 🎅🏾',
          body:
            'Get jolly and make your first deposit to Zeta, so you and #partner# can spend and save smarter together in 2022'
        }
      }

      def process
        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          meta: meta
        ).create
      end

      def process_async
        process
      end
    end
  end
end

# Dec 24th
# Ho Ho Hold onto that cash :santa::skin-tone-4:
# Get jolly and make your first deposit to Zeta, so you and #partner# can spend and save smarter together in 2022

# Dec 28th
# Close out 2021 strong :muscle:
# Fund your Zeta account and get those finances with #partner# on track

# Dec 30th or 31st (late AM)
# :confetti_ball: Don’t wait until the ball drops..
# Add funds to your Zeta account and get going on Team #name#’s top goal for 2022

# Jan 4th
# Get on the right track :runner:
# Or Crush your New Years’ Resolutions :sports_medal:
# Fund your Zeta account to get your spending & savings automated in ‘22

# Jan 10th
# Start making #moneymoves :man_dancing:
# Fund your Zeta account and get those #NewYearNewYou finances with #partner# on track
