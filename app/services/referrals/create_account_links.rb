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
            slug: Referrals::Slug.new(u.first_name.parameterize).generate
          )
        end
      end
    end

    private

    attr_reader :account

    def offer
      ReferralOffer.find_by(code: ::ReferralOffer::DEFAULT)
    end
  end
end
