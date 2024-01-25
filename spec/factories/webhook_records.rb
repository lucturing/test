# == Schema Information
#
# Table name: webhook_records
#
#  id           :bigint           not null, primary key
#  notes        :string
#  params       :jsonb
#  processed_at :datetime
#  source       :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
# Indexes
#
#  index_webhook_records_on_source_and_processed_at  (source,processed_at)
#

FactoryBot.define do
  factory :webhook_record do
    params { "" }
    source { "MyString" }
  end
end
