module ReferralOwnerable
  extend ActiveSupport::Concern

  included do
    has_many :referral_links, as: :owner
    has_many :active_referral_links,
             -> { active },
             as: :owner,
             class_name: ReferralLink.name
    has_many :referral_logs, through: :referral_links

    def active_referral_offer
      @active_referral_offer ||= active_referral_link&.referral_offer
    end

    def active_referral_link
      @active_referral_link ||=
        referral_links
          .joins(:referral_offer)
          .where(referral_offer: { code: ::ReferralOffer::DEFAULT })
          .active
          .first
    end

    def referral_share_link
      active_referral_link&.share_url
    end
  end
end
