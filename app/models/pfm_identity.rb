# == Schema Information
#
# Table name: reportable_identities
#
#  id                 :bigint           not null, primary key
#  cohort_name        :string
#  connection         :string
#  deleted_at         :datetime
#  deletion_grouping  :string
#  deletion_reason    :string
#  engagement_status  :string
#  ip_address         :string
#  language           :string
#  merge_type         :string
#  mobile_type        :string
#  phone_number       :string
#  platform           :string
#  screen_height      :integer
#  screen_pixel_depth :integer
#  screen_width       :integer
#  source_type        :string           default("User"), not null
#  status             :string
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  global_id          :uuid             not null
#  relationship_id    :integer
#  source_id          :integer
#
# Indexes
#
#  index_reportable_identities_on_engagement_status          (engagement_status)
#  index_reportable_identities_on_ip_address                 (ip_address)
#  index_reportable_identities_on_mobile_type                (mobile_type)
#  index_reportable_identities_on_phone_number               (phone_number)
#  index_reportable_identities_on_source_id_and_source_type  (source_id,source_type) UNIQUE
#  index_reportable_identities_on_source_type                (source_type)
#  index_reportable_identities_on_status                     (status)
#

class PfmIdentity < PfmBase
  self.table_name = 'reportable_identities'

  has_many :analytics_events, foreign_key: :reportable_identity_id
  has_many :events, foreign_key: :reportable_identity_id, class_name: 'PfmEvent'

  belongs_to :source, polymorphic: true, optional: true
  validates_uniqueness_of :source_id, scope: :source_type
end
