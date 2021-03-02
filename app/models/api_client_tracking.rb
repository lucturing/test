# == Schema Information
#
# Table name: api_client_trackings
#
#  id             :bigint           not null, primary key
#  deactivated_at :datetime
#  source_type    :string           not null
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  api_client_id  :integer          not null
#  source_id      :integer          not null
#
# Indexes
#
#  index_api_client_trackings_on_api_client_id              (api_client_id)
#  index_api_client_trackings_on_deactivated_at             (deactivated_at)
#  index_api_client_trackings_on_source_id_and_source_type  (source_id,source_type)
#
class ApiClientTracking < ApplicationRecord
  belongs_to :api_client
  belongs_to :source, polymorphic: true

  scope :active, -> { where(deactivated_at: nil) }

  def deactivate!
    update(deactivated_at: Time.now.utc) unless deactivated_at
  end
end
