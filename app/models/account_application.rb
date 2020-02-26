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
#  product_id           :integer          not null
#  user_id              :integer          not null
#
# Indexes
#
#  index_account_applications_on_status   (status)
#  index_account_applications_on_user_id  (user_id)
#

class AccountApplication < ApplicationRecord
  belongs_to :user
  belongs_to :product
  has_many :galileo_api_logs, as: :source
  has_one :account

  attr_reader :galileo_account
  delegate :profile, to: :user

  SYSTEM_USER = Admin.find_by(email: 'engineering@askzeta.com')

  def valid_for_submission?
    persisted? && status == 'pending' && profile_snapshot.present? && !missing_submission_keys.present?
  end

  def missing_submission_keys
    (profile_snapshot || {
      city: nil,
      country: nil,
      date_of_birth: nil,
      email: nil,
      first_name: nil,
      individual_annual_income: nil,
      last_name: nil,
      occupation: nil,
      pay_frequency: nil,
      phone_number: nil,
      source_of_income: nil,
      state: nil,
      street_address_1: nil,
      street_address_2: nil,
      zipcode: nil
    }).select{ |k,v| v.nil? || v.empty? }.keys - ['street_address_2']
  end

  def success?
    response == 'success'
  end

  def account_holder_id
    ssn = profile.decrypted_ssn(
      decrypter: SYSTEM_USER,
      reason: 'Account application submittal'
    )
    ssn.present? ? ssn.gsub("-", '') : nil
  end

  def submit
    save_profile_snapshot
    @galileo_account = Galileo::Account.new(application: self)
    if user.is_partner? && user.partner
      primary_account = user.partner.accounts.last
      return false unless primary_account
      @galileo_account.create(primary_account: primary_account)
      if success?
        ActivityEvent.create(event: 'account_created_as_partner', user: user)
      else
        ActivityEvent.create(event: 'account_denied_as_partner', user: user)
      end
    else
      @galileo_account.create
      if success?
        ActivityEvent.create(event: 'account_created_as_primary', user: user)
      else
        ActivityEvent.create(event: 'account_denied_as_primary', user: user)
      end
    end
  end

  def save_profile_snapshot
    update(
      profile_snapshot: {
        city: profile.city,
        country: 'USA',
        date_of_birth: profile.date_of_birth,
        email: user.email,
        first_name: user.first_name,
        individual_annual_income: profile.individual_annual_income,
        last_name: user.last_name,
        occupation: profile.occupation.to_s.gsub(/[^0-9a-zA-Z]+/, ', '),
        pay_frequency: profile.pay_frequency,
        phone_number: user.phone_number.to_s.gsub(/\W/, ''),
        source_of_income: profile.source_of_income,
        state: profile.state,
        street_address_1: profile.street_address_1,
        street_address_2: profile.street_address_2,
        zipcode: profile.zipcode
      }
    )
  end

  %w(
    city
    country
    date_of_birth
    email
    first_name
    individual_annual_income
    last_name
    occupation
    pay_frequency
    phone_number
    source_of_income
    state
    street_address_1
    street_address_2
    zipcode
  ).map do |profile_attr|
    define_method "submitted_#{profile_attr}" do
      profile_snapshot[profile_attr.to_s]
    end
  end
end
