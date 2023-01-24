module Activity
  module Holidays
    class FundReminder < Activity::Base
      include ApplicationHelper
      EVENT = 'holiday_fund_reminder'

      TITLES = {
        dec_22: {
          title: '‘Tis the Season 🎄'
        },
        dec_24: {
          title: 'Ho Ho Hold onto that cash 🎅🏾'
        },
        dec_28: {
          title: "Close out #{Time.current.year} strong 💪"
        },
        dec_31: {
          title: '🎊 Don’t wait until the ball drops..'
        },
        jan_4: {
          title: 'Get on the right track 🏃'
        },
        jan_10: {
          title: 'Start making #moneymoves 🕺'
        }
      }

      VALID_DATES = TITLES.keys

      def account
        @account ||= user.accounts.find_by(id: meta['account_id'])
      end

      def team_name
        @team_name ||= account&.team&.name
      end

      def date_slug
        @date_slug ||= metadata.fetch(:date_slug, nil).to_sym
      end

      def metadata
        @metadata ||= meta&.with_indifferent_access || {}
      end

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
        TITLES[date_slug][:title]
      end

      def body
        if account.joint?
          joint_account_body
        elsif account.individual?
          individual_account_body
        end
      end

      def joint_account_body
        case date_slug
        when :dec_22
          "Get your Zeta cards for the holidays - simply make your first deposit (cash, not coal) and we'll send 'em your way."
        when :dec_24
          "Get jolly and make your first deposit to Zeta, so #{(['you'] + account.owners.where.not(id: user.id).map(&:first_name)).to_sentence} can spend and save smarter together in #{1.year.from_now.year}."
        when :dec_28
          "Fund your Zeta account and get those finances with #{account.owners.where.not(id: user.id).map(&:first_name).to_sentence} on track."
        when :dec_31
          "Add funds to your Zeta account and get going on Team #{team_name.possessive} top goal for #{1.year.from_now.year}."
        when :jan_4
          "Fund your Zeta account to get your spending & savings automated in #{1.year.from_now.year}."
        when :jan_10
          "Fund your Zeta account and get those #NewYearNewYou finances with #{account.owners.where.not(id: user.id).map(&:first_name).to_sentence} on track."
        end
      end

      def individual_account_body
        case date_slug
        when :dec_22
          "Get your Zeta cards for the holidays - simply make your first deposit (cash, not coal) and we'll send 'em your way."
        when :dec_24
          "Get jolly and make your first deposit to Zeta, so you can spend and save smarter together in #{1.year.from_now.year}."
        when :dec_28
          'Fund your Zeta account and get those finances on track.'
        when :dec_31
          "Add funds to your Zeta account and get going on your top goal for #{1.year.from_now.year}."
        when :jan_4
          "Fund your Zeta account to get your spending & savings automated in #{1.year.from_now.year}."
        when :jan_10
          'Fund your Zeta account and get those #NewYearNewYou finances with on track.'
        end
      end

      def process_async
        process
      end
    end
  end
end
