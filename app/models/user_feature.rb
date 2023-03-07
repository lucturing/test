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

  enum name: { personal_account: PERSONAL_ACCOUNT, affirm: AFFIRM }
end
