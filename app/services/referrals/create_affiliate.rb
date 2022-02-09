module Referrals
  class CreateAffiliate
    class SlugNotUniqueError < StandardError
    end
    attr_reader :name, :slug, :offer

    def initialize(name:, offer:, slug: nil)
      @name = name
      @slug = slug
      @offer = offer
    end

    def process
      if ReferralLink.exists?(slug: formatted_slug)
        raise SlugNotUniqueError, "Slug #{formatted_slug} is already in use."
      end

      if affiliate.persisted?
        ReferralLink.create(
          owner: affiliate,
          referral_offer: offer,
          slug: formatted_slug
        )
      end
    end

    private

    attr_reader :account

    def affiliate
      @affiliate ||= Affiliate.create(name: name, default_slug: formatted_slug)
    end

    def formatted_slug
      slug.present? ? slug.parameterize : name.parameterize
    end
  end
end
