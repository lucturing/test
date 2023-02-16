module Referrals
  class CreateAccountLinks
    def initialize(account:)
      @account = account
    end

    def process
      return unless offer.present?

      account.users.each do |u|
        next if u.active_referral_link.present?

        begin
          ReferralLink.create(
            owner: u,
            referral_offer: offer,
            slug: slug(u.first_name.parameterize)
          )
        rescue ActiveRecord::RecordNotUnique
          true
        end
      end
    end

    private

    attr_reader :account

    def offer
      ReferralOffer.find_by(code: 'default')
    end

    def slug(name)
      existing_slug_count = ReferralLink.where("slug LIKE '#{name}%'").count
      existing_slug_count > 0 ? "#{name}-#{existing_slug_count}" : name
    end
  end
end
