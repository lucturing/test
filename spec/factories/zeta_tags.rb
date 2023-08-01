# == Schema Information
#
# Table name: zeta_tags
#
#  id         :bigint           not null, primary key
#  deleted_at :datetime
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :bigint           not null
#
# Indexes
#
#  index_zeta_tags_on_deleted_at  (deleted_at)
#  index_zeta_tags_on_lower_name  (lower((name)::text)) UNIQUE
#  index_zeta_tags_on_user_id     (user_id) UNIQUE WHERE (deleted_at IS NULL)
#
FactoryBot.define do
  factory :zeta_tag do
    user { create(:user) }
    name do
      "#{user.first_name} #{user.last_name} #{SecureRandom.hex(4)}".parameterize
    end
  end
end
