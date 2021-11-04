# == Schema Information
#
# Table name: comments
#
#  id                  :bigint           not null, primary key
#  asset_deleted_at    :datetime
#  asset_key           :string
#  asset_type          :string
#  body                :string           not null
#  comment_type        :string
#  creator_type        :string           not null
#  deleted_at          :datetime
#  format              :string           default("text"), not null
#  link_target         :string
#  stripped_body       :string
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  asset_deleted_by_id :integer
#  asset_id            :integer
#  conversation_id     :integer
#  creator_id          :integer          not null
#  deleted_by_id       :datetime
#
# Indexes
#
#  index_comments_on_asset_id                     (asset_id)
#  index_comments_on_comment_type                 (comment_type)
#  index_comments_on_conversation_id              (conversation_id)
#  index_comments_on_creator_type_and_creator_id  (creator_type,creator_id)
#  index_comments_on_deleted_at                   (deleted_at)
#

FactoryBot.define do
  factory :comment do
    body { "MyString" }
    creator { create(:user) }
    conversation { create(:conversation) }
  end
end
