# == Schema Information
#
# Table name: features
#
#  id          :bigint           not null, primary key
#  description :string
#  name        :string
#  type        :string           default("UserFeature"), not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
# Indexes
#
#  index_features_on_name  (name) UNIQUE
#
class TeamFeature < Feature
  ADDITIONAL_OWNERS = 'additional_owners'
  CARDS_PLUS = 'cards_plus'
  COMPANIONS = 'companions'
  SMART_BILLS = 'smart_bills'
  PAYCHECK_AUTOMATION = 'paycheck_automation'
  MULTI_DISBURSEMENT_TRANSFERS = 'multi_disbursement_transfers'
  ZETA_PAY = 'zeta_pay'
  SMARTER_ALERTS = 'smarter_alerts'

  ENABLED_FOR_ALL = [ZETA_PAY, COMPANIONS].freeze
  ENABLED_FOR_JOINT = [ADDITIONAL_OWNERS].freeze

  enum name: {
    additional_owners: ADDITIONAL_OWNERS,
    cards_plus: CARDS_PLUS,
    companions: COMPANIONS,
    smart_bills: SMART_BILLS,
    paycheck_automation: PAYCHECK_AUTOMATION,
    multi_disbursement_transfers: MULTI_DISBURSEMENT_TRANSFERS,
    zeta_pay: ZETA_PAY,
    smarter_alerts: SMARTER_ALERTS
  }

  def self.set_up_for(team)
    ENABLED_FOR_ALL.each do |feature_name|
      feature = find_by(name: feature_name)
      if feature.blank?
        ErrorLog.create(
          message:
            "Failed to enable #{feature_name} feature (not found) for Team",
          location: "#{self.class.name}#set_up_for",
          source: team,
          data: {
            feature_name:,
            team_id: team.id
          }
        )
        next
      end
      Features::Flipper.new(owner: team, feature:).enable
    end

    return unless team.reload.joint?

    ENABLED_FOR_JOINT.each do |feature_name|
      feature = find_by(name: feature_name)
      if feature.blank?
        ErrorLog.create(
          message:
            "Failed to enable #{feature_name} feature (not found) for Team",
          location: "#{self.class.name}#set_up_for",
          source: team,
          data: {
            feature_name:,
            team_id: team.id
          }
        )
        next
      end
      Features::Flipper.new(owner: team, feature:).enable
    end
  end
end
