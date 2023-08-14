module Activity
  module Accounts
    module DirectDeposit
      class Reminder < Activity::Base
        include ApplicationHelper
        EVENT = 'direct_deposit_reminder'

        def push_part
          meta['push_part']
        end

        def account
          @account ||= user.accounts.find_by(id: meta['account_id'])
        end

        def title
          if push_part == 'pt_1'
            "Get VIP status and earn #{Account.current_vip_apy}% APY on your account"
          elsif push_part == 'pt_2'
            '💡 Zeta Insider Tip:'
          elsif push_part == 'pt_3'
            'Put your Zeta account on auto-pilot 💸'
          elsif push_part == 'pt_4'
            'We wanna make you a VIP'
          elsif push_part == 'pt_5'
            "Unlock #{Account.current_vip_apy}% APY & other perks for free"
          end
        end

        def body
          if push_part == 'pt_1'
            'You can get upgraded to VIP for free when you have qualifying direct deposits to your Zeta account.'
          elsif push_part == 'pt_2'
            'Link direct deposit to Zeta so your card is always ready to go'
          elsif push_part == 'pt_3'
            'Link direct deposit so you can automate your money.'
          elsif push_part == 'pt_4'
            "Make qualifying direct deposits or keep an average daily balance of #{cents_to_dollars_string(Account::VIP_AVG_BALANCE_THRESHOLD)} in your Zeta account and we'll make you a VIP that earns #{Account.current_vip_apy}% APY & more"
          elsif push_part == 'pt_5'
            "Make qualifying direct deposits or keep an average daily balance of #{cents_to_dollars_string(Account::VIP_AVG_BALANCE_THRESHOLD)} in your Zeta account and become a VIP"
          end
        end

        def process
          return unless user&.push_tokens.present? && title && body && account

          alert =
            Alert.create(
              user: user,
              title: title,
              subtitle: body,
              event: EVENT,
              team: account&.team,
              meta: meta.merge(grouping: 'direct_deposit')
            )

          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: EVENT,
            meta:
              meta.merge(
                grouping: 'direct_deposit',
                alert_id: alert.id,
                team_id: account&.team&.id
              )
          ).create
        end

        def process_async
          process
        end
      end
    end
  end
end
