# == Schema Information
#
# Table name: account_applications
#
#  id                   :bigint           not null, primary key
#  profile_snapshot     :jsonb
#  response             :string
#  response_status_code :string
#  response_timestamp   :datetime
#  status               :string           default("pending"), not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  external_id          :uuid             not null
#  user_id              :integer          not null
#
# Indexes
#
#  index_account_applications_on_status   (status)
#  index_account_applications_on_user_id  (user_id)
#

class AccountApplication < ApplicationRecord
  belongs_to :user
  has_many :galileo_api_logs, as: :source

  attr_reader :galileo_account
  delegate :first_name, :last_name, :phone_number, :profile, to: :user

  SYSTEM_USER = Admin.find_by(email: 'engineering@askzeta.com')

  def valid_for_submission?
    status == 'pending' && profile_snapshot.present? && !missing_submission_keys.present?
  end

  def missing_submission_keys
    profile_snapshot.select{ |k,v| v.nil? || v.empty? }.keys - ['street_address_2']
  end

  def product_id
    ENV.fetch('GALIELO_MC_PRODUCT_ID')
  end

  def account_holder_id
    ssn = user.profile.decrypted_ssn(
      decrypter: SYSTEM_USER,
      reason: 'Account application submittal'
    )
    ssn.present? ? ssn.gsub("-", '') : nil
  end

  def submit
    save_profile_snapshot
    @galileo_account = Galileo::Account.new(application: self)
    @galileo_account.create
  end

  def save_profile_snapshot
    update(
      profile_snapshot: {
        city: profile.city,
        country: 'USA',
        date_of_birth: profile.date_of_birth,
        email: user.email,
        first_name: first_name,
        individual_annual_income: profile.individual_annual_income,
        last_name: last_name,
        occupation: profile.occupation,
        pay_frequency: profile.pay_frequency,
        phone_number: phone_number.to_s.gsub(/\W/, ''),
        source_of_income: profile.source_of_income,
        state: profile.state,
        street_address_1: profile.street_address_1,
        street_address_2: profile.street_address_2,
        zipcode: profile.zipcode
      }
    )
  end
end
