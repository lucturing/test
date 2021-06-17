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
  belongs_to :user
  belongs_to :account

  after_commit :mark_complete, if: :should_mark_complete?

  def complete?
    [
      date_of_birth,
      ssn_token,
      ssn_last_4,
      city,
      state,
      street_address_1,
      zipcode
    ].all?(&:present?)
  end

  private

  def mark_complete
    update!(completed_at: Time.current)
  end

  def should_mark_complete?
    completed_at.blank? && complete?
  end
end
