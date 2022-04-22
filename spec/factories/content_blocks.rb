# == Schema Information
#
# Table name: content_blocks
#
#  id           :bigint           not null, primary key
#  content      :text             not null
#  content_type :string           default("markdown"), not null
#  key          :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
# Indexes
#
#  index_content_blocks_on_key  (key) UNIQUE
#
FactoryBot.define do
  factory :content_block do
    key { SecureRandom.hex }
    content_type { 'markdown' }
    content { 'MyText' }
  end
end
