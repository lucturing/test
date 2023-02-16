# == Schema Information
#
# Table name: content_updates
#
#  id           :bigint           not null, primary key
#  app_version  :integer
#  body         :string           not null
#  cta_location :string
#  cta_text     :string
#  image_url    :string
#  segment      :string           default("unrestricted")
#  title        :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  creator_id   :integer          not null
#
# Indexes
#
#  index_content_updates_on_app_version  (app_version)
#
FactoryBot.define do
  factory :content_update do
    title { 'MyString' }
    body { 'MyString' }
    association(:creator, factory: :admin)
    app_version { 'MyString' }
  end
end
