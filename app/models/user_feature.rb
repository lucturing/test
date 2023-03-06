# == Schema Information
#
# Table name: user_features
#
#  id          :bigint           not null, primary key
#  description :string
#  name        :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
# Indexes
#
#  index_user_features_on_name  (name) UNIQUE
#
class UserFeature < ApplicationRecord
  PERSONAL_ACCOUNT = 'personal_account'
  SMART_BILLS = 'smart_bills'
  AFFIRM = 'affirm'

  has_many :user_feature_accesses
  has_many :users, through: :user_feature_accesses

  has_many :enabled_user_feature_accesses,
           -> { enabled },
           class_name: UserFeatureAccess.name
  has_many :enabled_users,
           through: :enabled_user_feature_accesses,
           source: :user

  enum name: {
         personal_account: PERSONAL_ACCOUNT,
         smart_bills: SMART_BILLS,
         affirm: AFFIRM
       }

  def enable_for(user:)
    return true if enabled_for?(user: user)
    record = user_feature_accesses.create_or_find_by(user: user)
    return true if record.enabled?
    notify_user(user: user)
    record.update(activated_at: Time.current)
  end

  def disable_for(user:)
    return true if !enabled_for?(user: user)
    record = user_feature_accesses.create_or_find_by(user: user)
    return true unless record.enabled?
    record.update(activated_at: nil)
  end

  def enabled_for?(user:)
    enabled_users.exists?(id: user.id)
  end

  private

  def notify_user(user:)
    case name
    when PERSONAL_ACCOUNT
      begin
        return if user.accounts.individual.open.exists?

        IdempotencyKey.create(
          key: "#{name}-enabled-for-user-#{user.id}",
          location: self.class.name,
          user_id: user.id
        )
        PersonalAccountMailer.allow_list_enabled(user: user).deliver
      rescue ActiveRecord::RecordNotUnique
        nil
      end
    else
      # do nothing, no comms required
    end
  end
end
