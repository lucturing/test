class BackfillMailingAddress < ActiveRecord::Migration[6.1]
  def change
    Profile.where.not(mailing_street_address_1: nil).map do |profile|
      u = profile.user
      unless u.onboarding_partner && u.onboarding_partner.profile.mailing_street_address_1.to_s.empty?
        next
      end
      u.onboarding_partner.profile.update(
        mailing_street_address_1: profile.mailing_street_address_1,
        mailing_street_address_2: profile.mailing_street_address_2,
        mailing_city: profile.mailing_city,
        mailing_state: profile.mailing_state,
        mailing_zipcode: profile.mailing_zipcode
      )
    end
  end
end
