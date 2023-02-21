module Referrals
  class Vip
    def initialize(user:, team:)
      @user = user
      @team = team
    end

    def enable
      if solo_pass_link.blank?
        ErrorLog.create(
          source: user,
          message: 'Could not enable referral link for solo_pass',
          location: "#{self.class}#enable",
          data: {
            user_id: user.id,
            team_id: team.id
          }
        )
        return
      end

      if solo_pass_link.persisted?
        solo_pass_link.reactivate(reason: 'VIP enabled')
      else
        solo_pass_link.update(slug: new_slug)
      end
    end

    def disable
      return unless solo_pass_link&.persisted?

      solo_pass_link&.deactivate(reason: 'VIP disabled')
    end

    private

    attr_reader :user, :team
    def solo_pass_link
      @solo_pass_link ||=
        ::ReferralOffer
          .find_by(code: ::ReferralOffer::SOLO_PASS)
          &.referral_links
          &.find_or_initialize_by(owner: user, team: team)
    end

    def new_slug
      Referrals::Slug.new(user.first_name.parameterize).generate
    end
  end
end
