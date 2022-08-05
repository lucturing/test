# == Schema Information
#
# Table name: bank_features
#
#  id                 :bigint           not null, primary key
#  activated_at       :datetime
#  name               :string           not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_id         :integer          not null
#  admin_overrider_id :integer
#
# Indexes
#
#  index_bank_features_on_account_id_and_name  (account_id,name) UNIQUE
#  index_bank_features_on_activated_at         (activated_at)
#
class BankFeature < ApplicationRecord
  belongs_to :account
  belongs_to :admin_overrider, optional: true, class_name: 'Admin'

  validates :name, :account_id, presence: true
  validates :name, inclusion: Bank::FEATURES.map(&:to_s)

  scope :active, -> { where.not(activated_at: nil) }
  scope :inactive, -> { where(activated_at: nil) }

  def enable!(admin: nil, skip_override: false)
    return true if active?
    return false if overriden? unless skip_override
    if update(activated_at: Time.current, admin_overrider: admin)
      SystemLog.create(
        context: 'info',
        event: 'feature_gate_enabled',
        object: account,
        message: "Feature '#{name}' enabled for account ##{account_id}",
        data: {
          account_id: account_id,
          feature: name
        }
      )
      true
    end
  end

  def disable!(admin: nil, skip_override: false)
    return true if !active?
    return false if overriden? unless skip_override

    if update(activated_at: nil, admin_overrider: admin)
      SystemLog.create(
        context: 'info',
        event: 'feature_gate_disabled',
        object: account,
        message: "Feature '#{name}' disabled for account ##{account_id}",
        data: {
          account_id: account_id,
          feature: name
        }
      )
      true
    end
  end

  def active?
    activated_at.present?
  end

  def overriden?
    admin_overrider_id.present?
  end
end
