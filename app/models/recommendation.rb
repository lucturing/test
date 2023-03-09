class Recommendation
  LOVE_NOTE_APP_VERSION = ENV.fetch('LOVE_NOTE_APP_VERSION', nil)
  class << self
    def affirm_signup
      {
        title: 'Buy now, pay later',
        body: 'Tap here to finance a purchase with Affirm.',
        cta_location: 'affirm',
        img_url:
          'https://d142whjg6dsdg2.cloudfront.net/mobile-assets/recommendation-assets/banknote.png',
        background_color: '#B0E6F2',
        position: 1
      }
    end

    def need_dd_tier
      {
        title: 'Earn 4x APY on your account',
        body: 'Tap to add Direct Deposit to Zeta.',
        cta_location: 'direct_deposit',
        img_url:
          'https://d142whjg6dsdg2.cloudfront.net/mobile-assets/recommendation-assets/zetacoins.png',
        background_color: '#B0E6F2',
        position: 2
      }
    end

    def love_note(partner_name)
      {
        title: 'Send a note of encouragement!',
        body: "Tap here to send #{partner_name} a quick note.",
        cta_location: 'love_note',
        img_url:
          'https://zeta-site-assets.s3.us-east-2.amazonaws.com/mobile-assets/recommendation-assets/heartenvelope.png',
        background_color: '#B0E6F2',
        position: 3
      }
    end

    def stay_in_sync
      {
        title: 'Want to stay in sync?',
        body:
          'Tap here to turn on notifications to stay up-to-date on your account.',
        cta_location: 'settings',
        img_url:
          'https://d142whjg6dsdg2.cloudfront.net/mobile-assets/recommendation-assets/mobileapp.png',
        background_color: '#B0E6F2',
        position: 4
      }
    end

    def get_help
      {
        title: 'Need help getting setup?',
        body: 'Tap to schedule a free 1:1 help session with your Concierge.',
        cta_location: 'https://zeta.life/MkSziy',
        img_url:
          'https://d142whjg6dsdg2.cloudfront.net/mobile-assets/recommendation-assets/yellowcrane.png',
        background_color: '#B0E6F2',
        position: 5
      }
    end

    def should_show_love_note?(team:, app_version:)
      !team.individual? &&
        Users::AppVersionGate.new(
          required_version: LOVE_NOTE_APP_VERSION,
          user_version: app_version
        ).access_permitted?
    end

    def should_show_affirm?(user:, app_version:)
      required_feature = UserFeature.affirm.first
      return unless required_feature&.enabled_for?(owner: user)

      Users::AppVersionGate.new(
        required_version: Affirm::Status::MINIMUM_APP_VERSION,
        user_version: app_version
      ).access_permitted? && Affirm::Status.new(user: user).needs_opt_in?
    end

    def should_show_stay_in_sync?(user:, team:)
      return true unless user.push_tokens.present?

      !team.push_updates_to?(user: user, type: :push_balance_updates) &&
        !team.push_updates_to?(user: user, type: :push_new_charges) &&
        !team.push_updates_to?(user: user, type: :push_partner_alerts)
    end

    def needs_dd_tier?(team:)
      return false if team.accounts.interest_ineligible.present?
      if team.on_dd_tier_for_month?(
           month: Date.today.month,
           year: Date.today.year
         ) ||
           team.on_dd_tier_for_month?(
             month: 1.month.from_now.month,
             year: 1.month.from_now.year
           )
        return false
      end
      true
    end

    def all_for_team(team:, user:, app_version: nil)
      recommendations = []
      if should_show_affirm?(user: user, app_version: app_version)
        recommendations << affirm_signup
      end
      recommendations << need_dd_tier if needs_dd_tier?(team: team)
      if should_show_love_note?(team: team, app_version: app_version)
        recommendations <<
          love_note(
            team.members.where.not(id: user.id).map(&:first_name).to_sentence
          )
      end
      if should_show_stay_in_sync?(user: user, team: team)
        recommendations << stay_in_sync
      end

      recommendations << get_help

      recommendations
    end
  end
end
