# == Schema Information
#
# Table name: companions
#
#  id                       :bigint           not null, primary key
#  city                     :string           not null
#  date_of_birth            :date             not null
#  deleted_at               :datetime
#  deleter_type             :string
#  email                    :string           not null
#  first_name               :string           not null
#  last_name                :string           not null
#  mailing_city             :string           not null
#  mailing_state            :string           not null
#  mailing_street_address_1 :string           not null
#  mailing_street_address_2 :string
#  mailing_zipcode          :string           not null
#  onboarded_as_adult       :boolean          default(FALSE), not null
#  phone_number             :string           not null
#  state                    :string           not null
#  street_address_1         :string           not null
#  street_address_2         :string
#  zipcode                  :string           not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer          not null
#  deleter_id               :integer
#  external_id              :string
#  host_user_id             :integer          not null
#  identity_id              :string           not null
#
# Indexes
#
#  index_companions_on_account_id              (account_id)
#  index_companions_on_deleted_at              (deleted_at)
#  index_companions_on_email_and_phone_number  (email,phone_number)
#  index_companions_on_external_id             (external_id)
#  index_companions_on_identity_id             (identity_id)
#
class Companion < ApplicationRecord
  belongs_to :account
  belongs_to :host_user, class_name: User.name, foreign_key: :host_user_id
  belongs_to :user,
             class_name: User.name,
             foreign_key: :identity_id,
             primary_key: :identity_id,
             optional: true
  belongs_to :deleter, polymorphic: true, optional: true
  has_many :cards
  has_many :person_applications,
           lambda {
             where(user_type: 'Companion')
           },
           as: :user
  has_many :account_applications, through: :person_applications
  has_many :monitoring_enrollments, as: :owner

  has_one :avatar,
          -> { where(deleted_at: nil) },
          class_name: 'Asset',
          as: :parent

  validates :first_name,
            :last_name,
            :phone_number,
            :email,
            :account_id,
            :host_user_id,
            :identity_id,
            :date_of_birth,
            :street_address_1,
            :city,
            :state,
            :zipcode,
            :mailing_street_address_1,
            :mailing_city,
            :mailing_state,
            :mailing_zipcode,
            presence: true

  scope :active, -> { where(deleted_at: nil) }

  alias_attribute :legal_first_name, :first_name
  attr_accessor :skip_upstream_update

  after_save :sync_with_upstream, if: :needs_upstream_updated?
  before_create :check_birthday

  def check_birthday
    self.onboarded_as_adult = date_of_birth.before?((18.years.ago + 1.day).to_date)
  end

  def legal_name
    "#{first_name} #{last_name}"
  end

  def active?
    deleted_at.nil?
  end

  def is_adult?
    date_of_birth <= 18.years.ago
  end

  def needs_upstream_updated?
    return false unless external_id.present?
    return false if skip_upstream_update

    saved_change_to_city? || saved_change_to_state? ||
      saved_change_to_street_address_1? || saved_change_to_street_address_2? ||
      saved_change_to_zipcode? || saved_change_to_mailing_city? ||
      saved_change_to_mailing_state? ||
      saved_change_to_mailing_street_address_1? ||
      saved_change_to_mailing_street_address_2? ||
      saved_change_to_mailing_zipcode? || saved_change_to_email ||
      saved_change_to_phone_number
  end

  def sync_with_upstream
    Companions::TpUpdaterJob.perform_later(companion_id: id)
  end

  def upstream_updater
    @upstream_updater ||= Companions::TpUpdater.new(companion: self)
  end

  def total_card_issuances_remaining
    1 - cards.active.count
  end

  def vault_client
    @vault_client ||= Vault::Client.new
  end

  def tp_data
    @tp_data ||= vault_client.person_api.get(id: external_id)&.data
  end

  def address
    Address::Domestic.new(
      city:,
      postal_code: zipcode,
      state:,
      street_line_1: street_address_1,
      street_line_2: street_address_2
    )
  end
end
