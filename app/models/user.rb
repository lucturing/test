# == Schema Information
#
# Table name: users
#
#  id          :bigint           not null, primary key
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  pfm_user_id :integer          not null
#
# Indexes
#
#  index_users_on_pfm_user_id  (pfm_user_id)
#

class User < ApplicationRecord
  belongs_to :pfm_user
  has_one :profile
  has_many :decryption_logs, as: :decrypter
  has_many :account_applications
  has_many :accounts

  %i(
    first_name
    last_name
    email
    phone_number
    global_tracking_id
    reportable_events
  ).map do |a|
    delegate a, to: :pfm_user
  end

  after_create :factory_associations

  {
    kevin: 'kevin@askzeta.com',
    onex: 'onex@askzeta.com',
    aditi: 'aditi@askzeta.com',
    jess: 'jessica@askzeta.com'
  }.map do |m, e|
    define_singleton_method "#{m}" do
      User.find(PfmUser.find_by(email: e).id)
    end

    define_method "#{m}?" do
      email == e
    end
  end

  def reportable_identity
    return @reportable_identity if @reportable_identity
    @reportable_identity = pfm_user.reportable_identity
    return @reportable_identity if @reportable_identity

    pfm_user.reportable_identity = Reportable::Identity.create(
      source_type: 'User',
      source_id: pfm_user.id
    )
    @reportable_identity = pfm_user.reportable_identity
  end

  def track_event(event:, event_at: Time.now.utc, meta: {})
    reportable_identity.reportable_events.create(
      event: event,
      event_at: event_at,
      meta: meta
    )
  end

  def factory_associations
    create_profile unless profile
  end

  def name
    [first_name, last_name].join(" ")
  end
end
