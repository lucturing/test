# == Schema Information
#
# Table name: profiles
#
#  id                          :bigint           not null, primary key
#  address_updated_at          :datetime
#  anniversary                 :date
#  citizenship                 :string
#  city                        :string
#  date_of_birth               :date
#  dec_2021_attestation_at     :datetime
#  individual_annual_income    :string
#  june_2022_attested_at       :datetime
#  legal_first_name            :string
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

class Profile < ApplicationRecord
  MAX_NAME_LENGTH = Users::NameValidator::MAX_NAME_LENGTH
  MAX_CITY_LENGTH = 18
  MAX_STREET_LENGTH = 35
  MAX_EMAIL_LENGTH = 50

  # encrypt_with_public_key :ssn, key_pair: URI.decode(ENV.fetch('SEC_KEY_1'))
  belongs_to :user
  has_many :decryption_logs, as: :source
  has_one :avatar,
          -> { where(deleted_at: nil) },
          class_name: 'Asset',
          as: :parent

  validates_presence_of :user_id
  has_paper_trail ignore: %i[
                    created_at
                    updated_at
                    ssn
                    ssn_iv
                    ssn_key
                    anniversary
                    dec_2021_attestation_at
                    rdc_jac_2022_attestation_at
                  ]

  before_create :set_default_citizenship
  after_update :release_last_ssn, if: :saved_change_to_ssn_token?
  after_save :run_account_feature_enabler,
             if: :saved_change_to_dec_2021_attestation_at?
  after_save :update_address_timestamp, if: :saved_change_to_address_fields?
  before_save :check_date_of_birth, if: :will_save_change_to_date_of_birth?

  validates :city,
            length: {
              maximum: MAX_CITY_LENGTH
            },
            allow_blank: true,
            allow_nil: true

  validates :mailing_city,
            length: {
              maximum: MAX_CITY_LENGTH
            },
            allow_blank: true,
            allow_nil: true

  def set_default_citizenship
    self.citizenship = 'US'
  end

  def editable?
    if user.accounts.not_closed.blank? && user.person_applications.present?
      return false
    end

    user
      .accounts
      .not_closed
      .pluck(:bank_id)
      .uniq
      .all? do |bank_id|
        user
          .accounts
          .not_closed
          .where(bank_id: bank_id)
          .minimum('accounts.created_at') < 30.days.ago
      end
  end

  def address
    Address::Domestic.new(
      city: city,
      postal_code: zipcode,
      state: state,
      street_line_1: street_address_1,
      street_line_2: street_address_2
    )
  end

  def mailing_address
    Address::Domestic.new(
      city: mailing_city,
      postal_code: mailing_zipcode,
      state: mailing_state,
      street_line_1: mailing_street_address_1,
      street_line_2: mailing_street_address_2
    )
  end

  def saved_change_to_address?
    saved_change_to_city? || saved_change_to_state? ||
      saved_change_to_street_address_1? || saved_change_to_street_address_2? ||
      saved_change_to_zipcode?
  end

  def saved_change_to_mailing_address?
    saved_change_to_mailing_city? || saved_change_to_mailing_state? ||
      saved_change_to_mailing_street_address_1? ||
      saved_change_to_mailing_street_address_2? ||
      saved_change_to_mailing_zipcode?
  end

  # change address fields invalidates any prior person applications
  def update_address_timestamp
    update(address_updated_at: Time.current)
    user.person_applications.usable.map(&:invalidate)
    sync_with_upstream
  end

  def sync_with_upstream
    Users::UpdateTpAddressJob.perform_later(user_id: user.id)
  end

  def saved_change_to_address_fields?
    saved_change_to_address? || saved_change_to_mailing_address?
  end

  def decrypted_ssn(decrypter:, reason: nil)
    log =
      DecryptionLog.new(
        decrypter: decrypter,
        source: self,
        field: 'ssn',
        notes: reason
      )
    if decryption_authorized(decrypter)
      log.result = 'authorized'
      log.save
      ssn.decrypt(ENV.fetch('SEC_PASS_1'))
    else
      log.result = 'unauthorized'
      log.save
      raise UnauthorizedDecryptionAttempt.new(
              "#{decrypter.class} ##{
                decrypter.id
              } cannot decrypt 'ssn' on Profile ##{id}"
            )
    end
  end

  def decryption_authorized(decrypter)
    if decrypter.respond_to?(:can_decrypt?) && decrypter.can_decrypt?
      return true
    end
    decrypter.id == user_id
  end

  def scrub_sensitive_data
    self[:ssn] = nil # needed to get around strongbox nil protections
    update(ssn_key: nil, ssn_iv: nil)
  end

  def release_last_ssn
    return if ssn_token_before_last_save.blank?

    TokenId::Ssn.delete_idempotency(
      token: ssn_token_before_last_save,
      idempotency_key: user.universal_id
    )

    SystemLog.create(
      object: self,
      context: 'info',
      event: 'ssn_released',
      message:
        'Released idempotency restriction due to Profile#ssn_token update',
      data: {
        automatic: true,
        old_token: ssn_token_before_last_save
      }
    )
  rescue TokenId::Ssn::TokenIdError => e
    ErrorLog.create(
      source: self,
      message: 'Could not release SSN token',
      location: "#{self.class}#release_last_ssn",
      data: {
        old_token: ssn_token_before_last_save,
        error_class: e.class.name,
        error_message: e.message
      }
    )
  end

  def release_ssn
    return if ssn_token.blank?

    TokenId::Ssn.delete_idempotency(
      token: ssn_token,
      idempotency_key: user.universal_id
    )
    SystemLog.create(
      object: self,
      context: 'info',
      event: 'ssn_released',
      message:
        'Released SSN idempotency restriction due to Profile#release_ssn',
      data: {
        automatic: true,
        old_token: ssn_token_before_last_save
      }
    )
  end

  def run_account_feature_enabler
    user.accounts.map do |a|
      Accounts::FeatureGate::Updater.new(account: a).process
    end
  end

  def check_date_of_birth
    return unless date_of_birth.nil?
    if date_of_birth_was.is_a?(Date)
      self.assign_attributes(date_of_birth: date_of_birth_was)

      ErrorLog.create(
        source: self,
        message: 'Attempted to nullify date_of_birth',
        location: "#{self.class}#check_date_of_birth",
        data: {
          date_of_birth: date_of_birth_was
        }
      )
    end
  end
end
