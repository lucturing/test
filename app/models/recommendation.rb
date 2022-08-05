class Recommendation
  class << self
    def need_dd_tier
      {
        title: 'Earn 4x more APY on your account',
        body: 'Tap to add Direct Deposit to Zeta.',
        cta_location: 'direct_deposit',
        img_url:
          'https://d142whjg6dsdg2.cloudfront.net/mobile-assets/recommendation-assets/zetacoins.png',
        background_color: '#B0E6F2',
        position: 1
      }
    end

    def stay_in_sync
      {
        title: 'Want to stay in sync?',
        body:
          'Tap here to turn on push notifications to stay up-to-date on your account.',
        cta_location: 'settings',
        img_url:
          'https://d142whjg6dsdg2.cloudfront.net/mobile-assets/recommendation-assets/mobileapp.png',
        background_color: '#B0E6F2',
        position: 2
      }
    end

    def get_help
      {
        title: 'Need some help getting setup?',
        body: 'Tap to schedule a free 1:1 help session with your Concierge.',
        cta_location: 'https://zeta.life/MkSziy',
        img_url:
          'https://d142whjg6dsdg2.cloudfront.net/mobile-assets/recommendation-assets/yellowcrane.png',
        background_color: '#B0E6F2',
        position: 3
      }
    end

    def should_show_stay_in_sync?(user:)
      return true unless user.push_tokens.present?

      !user.push_balance_updates && !user.push_new_charges &&
        !user.push_partner_alerts
    end

    def all_for_team(team:, user:)
      recommendations = []
      recommendations << need_dd_tier unless team.on_dd_tier_for_month?
      recommendations << stay_in_sync if should_show_stay_in_sync?(user: user)

      recommendations << get_help

      recommendations
    end
  end
end
