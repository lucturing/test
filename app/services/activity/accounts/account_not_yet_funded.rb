module Activity
  module Accounts
    class AccountNotYetFunded < Activity::Base
      include ApplicationHelper

      EVENT = 'account_not_yet_funded'

      def account
        @account ||= user.accounts.find_by(id: meta['id'])
      end

      def process
        if days_since_open == 1
          return if account.account_type == 'individual'
          Mailchimp::Journeys.new(
            user: user,
            journey_name: 'welcome_pt_2_unfunded'
          ).process
          return # dont send pushes
        elsif days_since_open == 2
          Mailchimp::Journeys.new(
            user: user,
            journey_name: 'welcome_pt_3_unfunded'
          ).process
        elsif days_since_open == 7
          Mailchimp::Journeys.new(
            user: user,
            journey_name: 'welcome_pt_4_unfunded'
          ).process
          return # dont send pushes
        elsif days_since_open == 10
          Mailchimp::Journeys.new(
            user: user,
            journey_name: 'welcome_pt_5_unfunded'
          ).process
          return # dont send pushes
        elsif days_since_open == 15
          Mailchimp::Journeys.new(
            user: user,
            journey_name: 'welcome_pt_6_unfunded'
          ).process
        elsif days_since_open == 22
          Mailchimp::Journeys.new(
            user: user,
            journey_name: 'welcome_pt_7_unfunded'
          ).process
        elsif days_since_open == 30
          Mailchimp::Journeys.new(
            user: user,
            journey_name: 'welcome_pt_8_unfunded'
          ).process
        end

        alert =
          Alert.create(
            user: user,
            title: title,
            subtitle: body,
            event: EVENT,
            team: account&.team
          )

        return unless user.push_tokens.present?
        PushNotifications::Creator.new(
          user: user,
          title: title,
          body: body,
          event: EVENT,
          meta:
            meta
              .except('days_since_open')
              .merge(
                grouping: 'overview',
                alert_id: alert.id,
                team_id: account&.team&.id
              )
        ).create
      end

      def process_async
        process
      end

      def days_since_open
        @days_since_open ||= meta['days_since_open']
      end

      def title
        case days_since_open
        when 2
          if account.joint?
            "Is Team #{team_name} ready to take the plunge? 💚"
          elsif account.individual?
            "Don't forget your debit card 💳"
          end
        when 5
          'You’re almost there...'
        when 12
          "Don't miss out 😩"
        when 15
          if account.joint?
            'Go for the goal 🏅'
          elsif account.individual?
            'Have goals? We got you 🤜 🤛'
          end
        when 22
          if account.joint?
            "🚨 Action Required: Team #{team_name} Debit Cards Pending"
          elsif account.individual?
            "🚨 Action Required: #{user.first_name.possessive} Debit Card Pending"
          end
        when 30
          if account.joint?
            "Team #{team_name.possessive} virtual cards are waiting  💳"
          elsif account.individual?
            'Did you know? 🤔'
          end
        when 45
          '⚠️ Low Balance Alert'
        when 60
          if account.joint?
            'It’s not you, it’s us 🤷'
          elsif account.individual?
            "Dude, where's my card? 🤷"
          end
        else
          'Fund your account'
        end
      end

      def body
        case days_since_open
        when 2
          if account.joint?
            'Fund your Zeta account to get your cards.'
          elsif account.individual?
            'Fund your account so we can ship your card.'
          end
        when 5
          if account.joint?
            "Tap to fund Team #{team_name} account."
          elsif account.individual?
            'Tap to fund your personal Zeta account.'
          end
        when 12
          'Fund your account to get your Zeta debit card.'
        when 15
          if account.joint?
            "Fund your Zeta account and start making progress towards Team #{team_name.possessive} goals."
          elsif account.individual?
            "Fund your Zeta account and let's make progress."
          end
        when 22
          'Fund your account, so we can ship your card.'
        when 30
          if account.joint?
            'Fund your Zeta Joint Account and start using your virtual cards!'
          elsif account.individual?
            'You can start using your virtual card. Simply tap to add funds.'
          end
        when 45
          if account.joint?
            "Tap to fund your Team #{team_name} Zeta Account."
          elsif account.individual?
            'Tap to add funds to your personal Zeta account.'
          end
        when 60
          if account.joint?
            "Wondering where your Team #{team_name} cards are? Tap for next steps."
          elsif account.individual?
            'Wondering where your personal Zeta debit card is? Tap for next steps.'
          end
        else
          'Tap here to get started funding your Zeta account'
        end
      end

      private

      def team_name
        @team_name ||= account&.team&.name
      end
    end
  end
end
