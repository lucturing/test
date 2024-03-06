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
class UserFeature < Feature
  PERSONAL_ACCOUNT = 'personal_account'
  AFFIRM = 'affirm'
  ASTRA = 'astra'

  ENABLED_BY_DEFAULT = [PERSONAL_ACCOUNT]

  enum name: {
         personal_account: PERSONAL_ACCOUNT,
         affirm: AFFIRM,
         astra: ASTRA
       }

  def self.set_up_for(user)
    ENABLED_BY_DEFAULT.each do |feature_name|
      feature = find_by(name: feature_name)
      if feature.blank?
        ErrorLog.create(
          message:
            "Failed to enable #{feature_name} feature (not found) for User",
          location: "#{self.class.name}#set_up_for",
          source: user,
          data: {
            feature_name: feature_name,
            user_id: user.id
          }
        )
        return
      end
      Features::Flipper.new(owner: user, feature: feature).enable
    end
  end
end
