# == Schema Information
#
# Table name: fbo_pending_migrations
#
#  id                       :bigint           not null, primary key
#  city                     :string
#  completed_at             :datetime
#  date_of_birth            :string
#  mailing_city             :string
#  mailing_state            :string
#  mailing_street_address_1 :string
#  mailing_street_address_2 :string
#  mailing_zipcode          :string
#  ssn_last_4               :string
#  ssn_token                :string
#  state                    :string
#  status                   :string
#  street_address_1         :string
#  street_address_2         :string
#  zipcode                  :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer
#  user_id                  :bigint
#
# Indexes
#
#  index_fbo_pending_migrations_on_user_id  (user_id)
#
class FboPendingMigration < ApplicationRecord
  ADDRESS_FIELDS = %w[
    mailing_city
    mailing_state
    mailing_street_address_1
    mailing_street_address_2
    mailing_zipcode
    city
    state
    street_address_1
    street_address_2
    zipcode
  ]

  belongs_to :user
  belongs_to :account

  after_commit :mark_complete, if: :should_mark_complete?

  # Default to the values on the profile if unspecified here
  ADDRESS_FIELDS.each do |field|
    define_method field do
      super() || user.profile.send(field.to_sym)
    end
  end

  def complete?
    ssn_token.present? && ssn_last_4.present?
  end

  def information_updated?
    existing = user.profile.attributes.slice(*ADDRESS_FIELDS)
    existing != attributes.slice(*ADDRESS_FIELDS)
  end

  private

  def mark_complete
    update!(completed_at: Time.current)
  end

  def should_mark_complete?
    completed_at.blank? && complete?
  end
end
