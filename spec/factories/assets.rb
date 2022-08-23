# == Schema Information
#
# Table name: assets
#
#  id              :bigint           not null, primary key
#  cdn_short_url   :string
#  creator_type    :string
#  deleted_at      :datetime
#  deleted_by_type :string
#  format          :string
#  key             :string
#  note            :string
#  parent_type     :string
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  creator_id      :integer
#  deleted_by_id   :integer
#  parent_id       :integer
#
FactoryBot.define do
  factory :asset do
    association(:creator, factory: :user)
    parent { creator.profile }
  end
end
