# == Schema Information
#
# Table name: profiles
#
#  id                          :bigint           not null, primary key
#  address_updated_at          :datetime
#  anniversary                 :date
#  citizenship                 :string           default("US"), not null
#  city                        :string
#  date_of_birth               :date
#  dec_2021_attestation_at     :datetime
#  deprecated_legal_first_name :string
#  individual_annual_income    :string
#  june_2022_attested_at       :datetime
#  mailing_city                :string
#  mailing_state               :string
#  mailing_street_address_1    :string
#  mailing_street_address_2    :string
#  mailing_zipcode             :string
#  occupation                  :string
#  pay_frequency               :string
#  rdc_jan_2022_attestation_at :datetime
#  source_of_income            :string
#  ssn                         :binary
#  ssn_iv                      :binary
#  ssn_key                     :binary
#  ssn_last_4                  :string
#  ssn_token                   :string
#  state                       :string
#  street_address_1            :string
#  street_address_2            :string
#  zipcode                     :string
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  user_id                     :integer          not null
#
# Indexes
#
#  index_profiles_on_june_2022_attested_at  (june_2022_attested_at)
#  index_profiles_on_user_id                (user_id) UNIQUE
#

FactoryBot.define do
  factory :profile do
    transient { skip_ssn_revocation { true } }
    date_of_birth { 18.years.ago }
    street_address_1 { Faker::Address.street_address }
    street_address_2 { Faker::Address.secondary_address }
    zipcode { Faker::Address.zip }
    city { Faker::Address.city.first(18) }
    state { Faker::Address.state }
    individual_annual_income { '75,000' }
    occupation { 'Software Developer' }
    source_of_income { 'Paycheck' }
    pay_frequency { 'semi-monthly' }
    ssn_last_4 { "#{rand(0..9)}#{rand(0..9)}#{rand(0..9)}#{rand(0..9)}" }

    after(:build) do |profile, e|
      if e.skip_ssn_revocation
        class << profile
          def release_last_ssn; end
        end
      end
    end
  end

  factory :empty_profile do
  end
end
