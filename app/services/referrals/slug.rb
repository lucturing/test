module Referrals
  class Slug
    def initialize(name)
      @name = name
    end

    def generate
      count = 0
      unique_slug = nil

      while count < 3 && unique_slug.blank?
        unique_slug = slug(name)
        count += 1
      end
      unique_slug
    end

    private

    attr_reader :name

    def slug(name)
      generated = "#{name}-#{SecureRandom.hex.first(5)}"
      ReferralLink.exists?(slug: generated) ? nil : generated
    end
  end
end
