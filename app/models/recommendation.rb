class Recommendation
  class << self
    def need_dd_tier
      {
        title: "Earn #{Account.current_vip_apy}% APY on your account",
        body: 'Tap to add Direct Deposit to Zeta.',
        cta_location: 'direct_deposit',
        img_url:
          'https://d142whjg6dsdg2.cloudfront.net/mobile-assets/recommendation-assets/zetacoins.png',
        background_color: '#B0E6F2',
        position: 1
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

    def additional_owner(team:)
      {
        title: 'Add members on your account',
        body: "Up to #{
          team.household.global_max_member_limit
        } members can share access.",
        cta_location: 'addAdditionalOwner',
        img_url:
          'https://d142whjg6dsdg2.cloudfront.net/mobile-assets/recommendation-assets/additionalowner.png',
        background_color: '#B0E6F2',
        position: 2
      }
    end

    def should_show_stay_in_sync?(user:, team:)
      return true unless user.push_tokens.present?

      !team.push_updates_to?(user:, type: :push_balance_updates) &&
        !team.push_updates_to?(user:, type: :push_new_charges) &&
        !team.push_updates_to?(user:, type: :push_partner_alerts)
    end

    def needs_dd_tier?(team:)
      return false if team.accounts.interest_ineligible.present?
      if team.is_vip_for_month?(
        month: Date.today.month,
        year: Date.today.year
      ) ||
         team.is_vip_for_month?(
           month: 1.month.from_now.month,
           year: 1.month.from_now.year
         )
        return false
      end

      true
    end

    def should_show_additional_owner?(team:)
      return false unless team.accounts.open.first&.initially_funded_at?
      return false unless team.feature_enabled?(TeamFeature::ADDITIONAL_OWNERS)

      # maxed out
      return false if team.household.globally_maxed_out?

      # not on individual account teams
      return false if team.accounts.one? && team.accounts.first.individual?

      true
    end

    def all_for_team(team:, user:, app_version: nil)
      recommendations = []

      recommendations << need_dd_tier if needs_dd_tier?(team:)
      if should_show_additional_owner?(team:)
        recommendations << additional_owner(team:)
      end
      if team.members.where.not(id: user.id).present?
        recommendations <<
          love_note(
            team.members.where.not(id: user.id).map(&:first_name).to_sentence
          )
      end
      recommendations << stay_in_sync if should_show_stay_in_sync?(user:, team:)

      recommendations << get_help

      recommendations
    end
  end
end
