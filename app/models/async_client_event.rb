# == Schema Information
#
# Table name: async_client_events
#
#  id           :bigint           not null, primary key
#  data         :jsonb
#  name         :string
#  processed_at :datetime
#  target       :string
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  user_id      :integer
#
# Indexes
#
#  index_async_client_events_on_user_id_and_processed_at  (user_id,processed_at)
#
class AsyncClientEvent < ApplicationRecord
  TARGET_LOCATIONS = %w[firebase none]
  belongs_to :user

  validates_presence_of :name, :target, :user_id

  validates :target, inclusion: TARGET_LOCATIONS
end
