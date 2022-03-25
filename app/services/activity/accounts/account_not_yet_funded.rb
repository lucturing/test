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

      private

      def title
        case days_since_open
        when 2
          'Ready To Take the Plunge Together? 💚'
        when 5
          'You’re almost there...'
        when 12
          '🚨 Action Required: Debit Cards Pending'
        when 15
          'Setting up goals is easy'
        when 22
          'Don’t miss out on the full experience:'
        when 30
          'Your virtual card is waiting  💳'
        when 45
          '⚠️ Zeta Low Balance Alert'
        when 60
          'It’s not you, it’s us 🤷'
        else
          'Fund your account'
        end
      end

      def body
        case days_since_open
        when 2
          if in_instant_issue_test?
            'Fund your Zeta account to use your Joint Cards.'
          else
            'Fund your Zeta account to get your Joint Cards.'
          end
        when 5
          'Tap to fund your Zeta Joint account'
        when 12
          if in_instant_issue_test?
            'Fund your account and use your new Zeta Joint Cards'
          else
            'Tap for more info'
          end
        when 15
          'Fund your Zeta Joint Account and start making progress towards your goals'
        when 22
          'Fund your account and get your Zeta Joint Cards'
        when 30
          'Fund your Zeta Joint Account and start using your virtual card!'
        when 45
          'Tap to fund your Zeta Joint Account'
        when 60
          if in_instant_issue_test?
            'Wondering where your virtual cards are? Tap for next steps'
          else
            'Wondering where your Zeta Joint Cards are? Tap for next steps'
          end
        else
          'Tap here to get started funding your Zeta account'
        end
      end

      def in_instant_issue_test?
        @in_instant_issue_test ||=
          account.product_test_participant?(
            test_name: ProductTests::Name::FUNDING_FLOW_V5_5,
            variant: 'test_b'
          )
      end
    end
  end
end
